#!/usr/bin/env node
/**
 * bluger Pure-Stdlib Node.js MCP Server (stdio JSON-RPC 2.0)
 * Exposes deterministic debugging helpers to Cursor, Claude Code, Windsurf, Cline,
 * Antigravity, Zed, and any MCP-compatible AI coding IDE.
 *
 * Usage:
 *   node skills/bluger/scripts/mcp_server.mjs [default-project-root]
 */
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";
import { spawnSync } from "node:child_process";

import { redactText } from "./redact.mjs";
import { getNextReportPath } from "./next-report-path.mjs";
import { validateReportContent } from "./validate-report.mjs";

const defaultRoot = path.resolve(process.argv[2] || process.cwd());

const TOOLS = [
  {
    name: "bluger_next_report_path",
    description: "Compute the next numbered debug report path (blu-result/bluger/reports/debug (N+1).md).",
    inputSchema: { type: "object", properties: { path: { type: "string" } } },
  },
  {
    name: "bluger_redact",
    description: "Redact API keys, JWTs, private keys, and connection credentials from log or report text.",
    inputSchema: {
      type: "object",
      properties: { text: { type: "string" }, file: { type: "string" }, in_place: { type: "boolean" } },
    },
  },
  {
    name: "bluger_validate_report",
    description: "Validate a bluger debug report for 5 required sections, file:line evidence, and zero secret leaks.",
    inputSchema: {
      type: "object",
      properties: { file: { type: "string" }, content: { type: "string" } },
    },
  },
  {
    name: "bluger_collect_context",
    description: "Collect git/non-git recent file context, bluarc map paths, and ecosystem test reports.",
    inputSchema: { type: "object", properties: { path: { type: "string" } } },
  },
];

const IGNORE_DIRS = new Set([
  ".git", "node_modules", "dist", "build", ".next", ".nuxt", "target",
  "vendor", "__pycache__", ".venv", "venv", "blu-result", ".agents",
]);

function walkRecentFiles(root, dir = root, out = []) {
  let entries;
  try {
    entries = fs.readdirSync(dir, { withFileTypes: true });
  } catch {
    return out;
  }
  for (const entry of entries) {
    if (entry.name.startsWith(".") || IGNORE_DIRS.has(entry.name)) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      walkRecentFiles(root, full, out);
    } else if (entry.isFile()) {
      try {
        const st = fs.statSync(full);
        const rel = path.relative(root, full).replace(/\\/g, "/");
        out.push({ mtime: st.mtimeMs, rel });
      } catch {
        // ignore unreadable files
      }
    }
  }
  return out;
}

function collectContext(rootDir) {
  const root = path.resolve(rootDir || defaultRoot);
  const is_git = fs.existsSync(path.join(root, ".git"));
  let git_status = "";
  let recent_commits = [];

  if (is_git) {
    const st = spawnSync("git", ["status", "-sb"], { cwd: root, encoding: "utf8" });
    if (st.status === 0) git_status = (st.stdout || "").trim();
    const lg = spawnSync("git", ["log", "-n", "10", "--oneline"], { cwd: root, encoding: "utf8" });
    if (lg.status === 0) recent_commits = (lg.stdout || "").trim().split(/\r?\n/).filter(Boolean);
  }

  const recentFiles = walkRecentFiles(root);
  recentFiles.sort((a, b) => b.mtime - a.mtime);
  const recently_modified_files = recentFiles.slice(0, 15).map((x) => x.rel);

  let bluarc_map = null;
  for (const cand of ["blu-result/bluarc/codebase-map.md", ".agents/codebase-map.md"]) {
    if (fs.existsSync(path.join(root, cand))) {
      bluarc_map = cand;
      break;
    }
  }

  const ecosystem_reports = [];
  for (const relDir of ["blu-result/blupaw/reports", "blu-result/bluapi/reports", "blu-result/bluger/reports"]) {
    const absDir = path.join(root, relDir);
    if (fs.existsSync(absDir)) {
      for (const entry of fs.readdirSync(absDir).filter((f) => f.endsWith(".md")).sort().slice(-5)) {
        ecosystem_reports.push(`${relDir}/${entry}`);
      }
    }
  }

  return {
    root,
    is_git,
    git_status,
    recent_commits,
    recently_modified_files,
    bluarc_map,
    ecosystem_reports,
  };
}

function send(obj) {
  process.stdout.write(JSON.stringify(obj) + "\n");
}

const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
rl.on("line", (rawLine) => {
  const line = rawLine.trim();
  if (!line) return;
  let req;
  try {
    req = JSON.parse(line);
  } catch {
    return;
  }
  const id = req.id;
  if (id === undefined || id === null) return;
  const method = req.method || "";
  const params = req.params || {};

  try {
    if (method === "initialize") {
      send({
        jsonrpc: "2.0",
        id,
        result: {
          protocolVersion: "2024-11-05",
          capabilities: { tools: {} },
          serverInfo: { name: "bluger-mcp", version: "1.1.0" },
        },
      });
    } else if (method === "tools/list") {
      send({ jsonrpc: "2.0", id, result: { tools: TOOLS } });
    } else if (method === "tools/call") {
      const tname = params.name || "";
      const targs = params.arguments || {};
      let output = "";
      if (tname === "bluger_next_report_path") {
        output = getNextReportPath(targs.path || defaultRoot);
      } else if (tname === "bluger_redact") {
        if (targs.file) {
          output = redactText(fs.readFileSync(targs.file, "utf8"));
          if (targs.in_place) fs.writeFileSync(targs.file, output, "utf8");
        } else {
          output = redactText(targs.text || "");
        }
      } else if (tname === "bluger_validate_report") {
        const txt = targs.content ?? fs.readFileSync(targs.file, "utf8");
        const errors = validateReportContent(txt);
        output = JSON.stringify({ valid: errors.length === 0, errors }, null, 2);
      } else if (tname === "bluger_collect_context") {
        output = JSON.stringify(collectContext(targs.path || defaultRoot), null, 2);
      } else {
        throw new Error(`Unknown tool: ${tname}`);
      }
      send({ jsonrpc: "2.0", id, result: { content: [{ type: "text", text: output }], isError: false } });
    } else if (method === "ping") {
      send({ jsonrpc: "2.0", id, result: {} });
    } else {
      send({ jsonrpc: "2.0", id, error: { code: -32601, message: `Method not found: ${method}` } });
    }
  } catch (err) {
    send({ jsonrpc: "2.0", id, result: { content: [{ type: "text", text: String(err?.message || err) }], isError: true } });
  }
});
