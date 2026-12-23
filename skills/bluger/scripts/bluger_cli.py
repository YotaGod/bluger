#!/usr/bin/env python3
"""
bluger Pure-Stdlib Python Helper CLI & MCP Server
Provides full parity with the Node.js helper scripts (`redact.mjs`,
`next-report-path.mjs`, `validate-report.mjs`) plus cross-language change context
collection and a stdio MCP server for Python/Rust/Go/Flutter/.NET environments
where Node.js may not be installed.

Usage:
  python bluger_cli.py next-report-path [project-root]
  python bluger_cli.py redact <file> [--in-place]
  python bluger_cli.py validate-report <report-path>
  python bluger_cli.py context [--path <dir>]
  python bluger_cli.py mcp [--path <dir>]

Dependencies: Pure Python 3 standard library.
"""

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

REDACT_PATTERNS = [
    (re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----[\s\S]*?-----END [A-Z0-9 ]*PRIVATE KEY-----"), "[REDACTED_PRIVATE_KEY]"),
    (re.compile(r"(\b(?:Authorization|Cookie|Set-Cookie|x-api-key|x-csrf-token):\s*(?:Bearer|Basic|Token)?\s*)[^\r\n]+", re.IGNORECASE), r"\1[REDACTED]"),
    (re.compile(r"(\bBearer\s+)[A-Za-z0-9\-._~+/]+=*", re.IGNORECASE), r"\1[REDACTED]"),
    (re.compile(r"\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b"), "[REDACTED_JWT]"),
    (re.compile(r"\bsk-ant-[A-Za-z0-9\-_]{20,}\b"), "[REDACTED_ANTHROPIC_KEY]"),
    (re.compile(r"\bsk-(?:proj-|svcacct-|admin-)?[A-Za-z0-9\-_]{20,}\b"), "[REDACTED_OPENAI_KEY]"),
    (re.compile(r"\bAIza[0-9A-Za-z\-_]{30,}\b"), "[REDACTED_GOOGLE_KEY]"),
    (re.compile(r"\b(?:sbp|sb_secret)_[0-9A-Za-z_-]{20,}\b"), "[REDACTED_SUPABASE_KEY]"),
    (re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b"), "[REDACTED_AWS_KEY]"),
    (re.compile(r"\bxox[baprs]-[0-9A-Za-z-]{10,}\b"), "[REDACTED_SLACK_TOKEN]"),
    (re.compile(r"\b(?:sk|pk|rk)_(?:live|test)_[A-Za-z0-9]{16,}\b"), "[REDACTED_KEY]"),
    (re.compile(r"\bwhsec_[A-Za-z0-9]{16,}\b"), "[REDACTED_WEBHOOK_SECRET]"),
    (re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})\b"), "[REDACTED_GH_TOKEN]"),
    (re.compile(r"([?&](?:api[_-]?key|secret|token|access_token|refresh_token|password|passwd|key)=)[^&\s\"'`]+", re.IGNORECASE), r"\1[REDACTED]"),
    (re.compile(r"(\\(?:[\"'])(?:api[_-]?key|secret|token|password|passwd|pwd|client_secret|access_token|refresh_token|service_role_key|anon_key|private_key)\\(?:[\"'])\s*:\s*\\(?:[\"']))[^\\\r\n]+", re.IGNORECASE), r"\1[REDACTED]"),
    (re.compile(r"(\b(?:api[_-]?key|secret|token|password|passwd|pwd|client_secret|access_token|refresh_token|service_role_key|anon_key|private_key|aws_secret_access_key)\s*[:=]\s*[\"']?)[^\s\"'`,;]+", re.IGNORECASE), r"\1[REDACTED]"),
    (re.compile(r"((?:postgres|postgresql|mysql|mongodb(?:\+srv)?|redis|amqp|mssql):\/\/[^:\s/]+:)[^\s/]+(@[^\s/]+)", re.IGNORECASE), r"\1[REDACTED]\2"),
]

REQUIRED_SECTIONS = [
    re.compile(r"^##\s+1\.\s+Symptom\s*/\s*Error", re.MULTILINE),
    re.compile(r"^##\s+2\.\s+Code Evidence\s*&\s*Investigation", re.MULTILINE),
    re.compile(r"^##\s+3\.\s+Root Cause", re.MULTILINE),
    re.compile(r"^##\s+4\.\s+Changes Made", re.MULTILINE),
    re.compile(r"^##\s+5\.\s+Verification Results", re.MULTILINE),
]

FILE_LINE_REGEX = re.compile(
    r"(?:^|[\s(`\"'\[])(?!https?://)(?:[A-Za-z0-9_.@/\\-]+\.[A-Za-z0-9]{1,12}|(?:src|app|apps|lib|cmd|pkg|internal|tests?|crates|packages|services|modules|scripts|components|routes|pages)/[A-Za-z0-9_./\\-]+):\d+\b"
)

SECRET_LEAK_PATTERNS = [
    re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----"),
    re.compile(r"\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b"),
    re.compile(r"\bsk-ant-[A-Za-z0-9\-_]{20,}\b"),
    re.compile(r"\bsk-(?:proj-|svcacct-|admin-)?[A-Za-z0-9\-_]{20,}\b"),
    re.compile(r"\bAIza[0-9A-Za-z\-_]{30,}\b"),
    re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b"),
    re.compile(r"\bxox[baprs]-[0-9A-Za-z-]{10,}\b"),
    re.compile(r"\b(?:sk|pk|rk)_(?:live|test)_[A-Za-z0-9]{16,}\b"),
    re.compile(r"\bwhsec_[A-Za-z0-9]{16,}\b"),
    re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})\b"),
    re.compile(r"[?&](?:api[_-]?key|secret|token|access_token|refresh_token|password|passwd)=(?!\[REDACTED\])[^&\s\"'`]+", re.IGNORECASE),
    re.compile(r"(?:postgres|postgresql|mysql|mongodb(?:\+srv)?|redis|amqp|mssql)://[^:\s/]+:(?!\[REDACTED\])[^@\s/]+@", re.IGNORECASE),
]

IGNORE_DIRS = {
    ".git", "node_modules", "vendor", "dist", "build", "out", "target",
    "__pycache__", ".venv", "venv", ".next", ".nuxt", ".cache", "blu-result",
}


def redact_text(text: str) -> str:
    out = str(text or "")
    for pat, repl in REDACT_PATTERNS:
        out = pat.sub(repl, out)
    return out


def get_next_report_path(project_root: str = ".") -> str:
    reports_dir = Path(project_root).resolve() / "blu-result" / "bluger" / "reports"
    reports_dir.mkdir(parents=True, exist_ok=True)
    max_n = 0
    for entry in reports_dir.iterdir():
        if entry.is_file():
            m = re.match(r"^debug \((\d+)\)\.md$", entry.name, re.IGNORECASE)
            if m:
                max_n = max(max_n, int(m.group(1)))
    return str(reports_dir / f"debug ({max_n + 1}).md")


def validate_report_content(content: str) -> list:
    if not content or not content.strip():
        return ["Report is empty."]
    errors = []
    for pat in REQUIRED_SECTIONS:
        if not pat.search(content):
            errors.append(f"Missing required section matching: {pat.pattern}")
    if not FILE_LINE_REGEX.search(content):
        errors.append("Missing file:line code evidence reference.")
    status_match = re.search(r"^-\s*\*\*Status:\*\*\s*(.+)$", content, re.MULTILINE)
    if status_match and re.search(r"Resolved\s*&\s*Verified", status_match.group(1), re.IGNORECASE):
        sec5_match = re.search(r"^##\s+5\.\s+Verification Results[\s\S]*$", content, re.MULTILINE)
        if sec5_match:
            primary = re.search(
                r"^-\s*\*\*Re-run of Failing Scenario:\*\*[\s\S]*?^\s*-\s*Result:\s*(.+)$",
                sec5_match.group(0),
                re.MULTILINE,
            )
            if primary and re.search(r"\b(?:NOT RUN|FAIL|BLOCKED)\b", primary.group(1), re.IGNORECASE):
                errors.append(f"Status claims 'Resolved & Verified' but Verification Results reports '{primary.group(1).strip()}'.")
    for leak in SECRET_LEAK_PATTERNS:
        if leak.search(content):
            errors.append(f"Potential unredacted secret detected ({leak.pattern}). Run redact helper before saving.")
    return errors


def collect_debug_context(project_root: str = ".") -> dict:
    """Gather git/non-git recent state, ecosystem reports, and bluarc map paths."""
    root = Path(project_root).resolve()
    is_git = (root / ".git").exists()
    git_status = ""
    recent_commits = []

    if is_git:
        try:
            res = subprocess.run(["git", "status", "-sb"], cwd=str(root), capture_output=True, text=True, timeout=5)
            if res.returncode == 0:
                git_status = res.stdout.strip()
            log_res = subprocess.run(["git", "log", "-n", "10", "--oneline"], cwd=str(root), capture_output=True, text=True, timeout=5)
            if log_res.returncode == 0:
                recent_commits = [ln for ln in log_res.stdout.splitlines() if ln.strip()]
        except Exception:
            pass

    # Non-git & fallback: top 15 recently modified source files
    recent_files = []
    for dp, dn, fn in os.walk(str(root)):
        dn[:] = [d for d in dn if d not in IGNORE_DIRS and not d.startswith(".")]
        for fname in fn:
            fpath = Path(dp) / fname
            try:
                mtime = fpath.stat().st_mtime
                rel = str(fpath.relative_to(root)).replace("\\", "/")
                recent_files.append((mtime, rel))
            except OSError:
                continue
    recent_files.sort(key=lambda x: -x[0])

    bluarc_map = None
    for cand in ("blu-result/bluarc/codebase-map.md", ".agents/codebase-map.md"):
        if (root / cand).is_file():
            bluarc_map = cand
            break

    ecosystem_reports = []
    for rdir in ("blu-result/blupaw/reports", "blu-result/bluapi/reports", "blu-result/bluger/reports"):
        p = root / rdir
        if p.is_dir():
            for md in sorted(p.glob("*.md"))[-5:]:
                ecosystem_reports.append(str(md.relative_to(root)).replace("\\", "/"))

    return {
        "root": str(root),
        "is_git": is_git,
        "git_status": git_status,
        "recent_commits": recent_commits,
        "recently_modified_files": [rel for _, rel in recent_files[:15]],
        "bluarc_map": bluarc_map,
        "ecosystem_reports": ecosystem_reports,
    }


MCP_TOOLS = [
    {
        "name": "bluger_next_report_path",
        "description": "Compute next numbered report path (blu-result/bluger/reports/debug (N+1).md).",
        "inputSchema": {"type": "object", "properties": {"path": {"type": "string"}}},
    },
    {
        "name": "bluger_redact",
        "description": "Redact API keys, JWTs, private keys, and credentials from log or report text.",
        "inputSchema": {
            "type": "object",
            "properties": {"text": {"type": "string"}, "file": {"type": "string"}, "in_place": {"type": "boolean"}},
        },
    },
    {
        "name": "bluger_validate_report",
        "description": "Validate a bluger debug report for 5 required sections, file:line evidence, and zero secret leaks.",
        "inputSchema": {
            "type": "object",
            "properties": {"file": {"type": "string"}, "content": {"type": "string"}},
        },
    },
    {
        "name": "bluger_collect_context",
        "description": "Collect git/non-git recent changes, bluarc map location, and ecosystem test reports.",
        "inputSchema": {"type": "object", "properties": {"path": {"type": "string"}}},
    },
]


def _send_mcp(obj: dict):
    sys.stdout.write(json.dumps(obj) + "\n")
    sys.stdout.flush()


def serve_mcp(default_path: str = "."):
    for raw in sys.stdin:
        line = raw.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except json.JSONDecodeError:
            continue
        req_id = req.get("id")
        if req_id is None:
            continue
        method = req.get("method", "")
        params = req.get("params") or {}
        try:
            if method == "initialize":
                _send_mcp({
                    "jsonrpc": "2.0", "id": req_id,
                    "result": {
                        "protocolVersion": "2024-11-05",
                        "capabilities": {"tools": {}},
                        "serverInfo": {"name": "bluger-mcp", "version": "1.1.0"},
                    },
                })
            elif method == "tools/list":
                _send_mcp({"jsonrpc": "2.0", "id": req_id, "result": {"tools": MCP_TOOLS}})
            elif method == "tools/call":
                tname = params.get("name", "")
                targs = params.get("arguments") or {}
                if tname == "bluger_next_report_path":
                    out = get_next_report_path(targs.get("path") or default_path)
                elif tname == "bluger_redact":
                    if targs.get("file"):
                        p = Path(targs["file"])
                        out = redact_text(p.read_text(encoding="utf-8"))
                        if targs.get("in_place"):
                            p.write_text(out, encoding="utf-8")
                    else:
                        out = redact_text(targs.get("text", ""))
                elif tname == "bluger_validate_report":
                    txt = targs.get("content") or Path(targs["file"]).read_text(encoding="utf-8")
                    errs = validate_report_content(txt)
                    out = json.dumps({"valid": len(errs) == 0, "errors": errs}, indent=2)
                elif tname == "bluger_collect_context":
                    out = json.dumps(collect_debug_context(targs.get("path") or default_path), indent=2)
                else:
                    raise ValueError(f"Unknown tool: {tname}")
                _send_mcp({"jsonrpc": "2.0", "id": req_id, "result": {"content": [{"type": "text", "text": out}], "isError": False}})
            elif method == "ping":
                _send_mcp({"jsonrpc": "2.0", "id": req_id, "result": {}})
            else:
                _send_mcp({"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": f"Method not found: {method}"}})
        except Exception as exc:
            _send_mcp({"jsonrpc": "2.0", "id": req_id, "result": {"content": [{"type": "text", "text": str(exc)}], "isError": True}})


def main():
    parser = argparse.ArgumentParser(description="bluger Python helper CLI & MCP server")
    sub = parser.add_subparsers(dest="cmd")

    p_next = sub.add_parser("next-report-path")
    p_next.add_argument("path", nargs="?", default=".")

    p_red = sub.add_parser("redact")
    p_red.add_argument("file", nargs="?", default="")
    p_red.add_argument("--in-place", action="store_true")

    p_val = sub.add_parser("validate-report")
    p_val.add_argument("file")

    p_ctx = sub.add_parser("context")
    p_ctx.add_argument("--path", default=".")

    p_mcp = sub.add_parser("mcp")
    p_mcp.add_argument("--path", default=".")

    args = parser.parse_args()
    if args.cmd == "next-report-path":
        print(get_next_report_path(args.path))
    elif args.cmd == "redact":
        if args.file:
            p = Path(args.file)
            cleaned = redact_text(p.read_text(encoding="utf-8"))
            if args.in_place:
                p.write_text(cleaned, encoding="utf-8")
            else:
                sys.stdout.write(cleaned)
        elif not sys.stdin.isatty():
            sys.stdout.write(redact_text(sys.stdin.read()))
        else:
            sys.exit(1)
    elif args.cmd == "validate-report":
        errs = validate_report_content(Path(args.file).read_text(encoding="utf-8"))
        if errs:
            for e in errs:
                print(f"ERROR: {e}", file=sys.stderr)
            sys.exit(1)
        print(f"OK: {args.file}")
    elif args.cmd == "context":
        print(json.dumps(collect_debug_context(args.path), indent=2))
    elif args.cmd == "mcp":
        serve_mcp(args.path)
    else:
        parser.print_help()


if __name__ == "__main__":
    main()
