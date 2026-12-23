# bluger

**Evidence-Based Root-Cause & Impact Tracing Skill for AI Coding Agents**

![bluger — Root-Cause Debugging for Any Stack & AI IDE](docs/bluger-overview.jpg)

`bluger` (`v1.1.0`) is an [Agent Skills Open Standard](https://agentskills.io/) skill that guides AI coding agents (Codex, Claude Code, Antigravity, Cursor, Windsurf, GitHub Copilot, Cline/Roo Code, Gemini CLI, OpenCode, and browser builders like Lovable, Bolt.new, v0, and Replit) through systematic root-cause debugging across **all programming languages**—grounding every diagnosis in error logs, `git diff` (or non-git recent file context), data flow, and architecture context rather than guesswork or symptom-masking.

---

## Why `bluger`?

Ad-hoc debugging often leads to trial-and-error edits, loosened assertions, inflated timeouts, or regressions in unrelated modules. `bluger` enforces a strict 4-step lifecycle:

1. **Evidence Collection:** Gather compiler errors, stack traces, and existing ecosystem test reports (`blu-result/blupaw/reports/`, `blu-result/bluapi/reports/`), then inspect `git status`/`git diff` (or non-git recent files).
2. **Architecture & Impact Tracing:** Read `blu-result/bluarc/codebase-map.md` (or `.agents/codebase-map.md`) to trace data flow and connected modules without blindly scanning the entire repository.
3. **Root-Cause Hypothesis & Minimal Fix:** Separate *symptom* from *root cause* using exact `file:line` evidence, then apply a minimal, targeted fix that preserves unrelated features.
4. **Verification & Reporting:** Re-run the failing scenario honestly, ensure `blu-result/` is listed in `.gitignore`, redact secrets, and write a numbered report to `blu-result/bluger/reports/debug (X).md`.

---

## Requirements

- **Linux / macOS:** `bash`, `curl`, `mktemp`
- **Windows:** PowerShell 5.1+ or PowerShell 7+ (`install.ps1` preserves UTF-8 BOM vs. no-BOM)
- **Optional Helper Runtimes:** **Node.js `>=18`** (for `*.mjs` helpers and `mcp_server.mjs`) **or Python 3** (for `bluger_cli.py`). Both are completely optional—the core debugging protocol works in any environment via [`zero-cli-prompt.md`](skills/bluger/references/zero-cli-prompt.md).

---

## Installation

> **Public Remote URL Note:** Anonymous requests to `raw.githubusercontent.com/YotaGod/bluger/main/...` require the `YotaGod/bluger` GitHub repository to be **Public** (while private, clone locally or use the Zero-CLI prompt below).

### Linux / macOS (Bash)

```bash
# Global install for all supported agents
curl -fsSL https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.sh | bash

# Project-scoped install (auto-detects IDEs in repo + installs universal .agents skill)
curl -fsSL https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.sh | bash -s -- --scope project

# Local clone: run from your target project root for all IDEs + rule files
/tmp/bluger/scripts/install.sh --scope project --agent every

# Upgrade existing installation
/tmp/bluger/scripts/install.sh --scope global --upgrade
```

### Windows (PowerShell)

```powershell
# Global install for all supported agents (iex-safe)
irm https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.ps1 | iex

# Project-scoped install (auto-detects IDEs in repo + installs universal .agents skill)
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.ps1))) -Scope project

# Local clone: run from your target project root for all IDEs + rule files
C:\path\to\bluger\scripts\install.ps1 -Scope project -Agent every

# Upgrade existing installation
C:\path\to\bluger\scripts\install.ps1 -Scope global -Upgrade
```

### Zero-CLI / Browser Builders (`Lovable`, `Bolt.new`, `v0`, `Replit`, `Chat`)

No terminal, Node.js, or Python needed: copy the universal custom instruction block from [`zero-cli-prompt.md`](skills/bluger/references/zero-cli-prompt.md) or [`docs/copy-paste-prompt.md`](docs/copy-paste-prompt.md).

### Optional MCP Server (`Cursor`, `Claude Code`, `Windsurf`, `Cline`, `Antigravity`)

Run either the Node.js or pure-stdlib Python stdio MCP server:

```bash
node <installed-skill>/scripts/mcp_server.mjs .
# or
python <installed-skill>/scripts/bluger_cli.py mcp --path .
```

### Installer Options

| Flag (Bash) | Parameter (PowerShell) | Description |
|---|---|---|
| `--scope <project\|global>` | `-Scope <project\|global>` | Install into current project or user home (default: `global`) |
| `--agent <all\|every\|codex\|claude\|antigravity\|cursor\|windsurf\|copilot\|cline\|gemini\|opencode\|universal>` | `-Agent <...>` | Target AI agent/IDE (`universal` = `.agents`, `all` = auto-detected IDEs + `.agents`, `every` = all IDEs + all rule files) |
| `--target <dir>` | `-Target <dir>` | Install into a custom target directory (overrides `--agent`) |
| `--dry-run` | `-DryRun` | Show planned actions without writing files |
| `--upgrade` | `-Upgrade` | Overwrite existing `bluger` skill files and clean stale files |
| `--uninstall` | `-Uninstall` | Remove installed `bluger` skill files and synced blocks |
| `--help` | `-Help` | Show help message |

---

## Uninstall & Troubleshooting

```bash
# Linux / macOS (from target project root for --scope project)
/path/to/bluger/scripts/install.sh --scope project --agent every --uninstall

# Windows (PowerShell)
C:\path\to\bluger\scripts\install.ps1 -Scope project -Agent every -Uninstall
```

- **Ownership & Type Guard:** Both installers refuse to overwrite or delete regular files or non-empty directories lacking `SKILL.md` with `name: bluger`.
- **Instruction File Sync:** `--scope project` syncs `AGENTS.md`, `CLAUDE.md`, `.github/copilot-instructions.md`, `.cursor/rules/bluger.mdc`, `.windsurfrules`, `.clinerules`, and `GEMINI.md`, removing only installer-managed `bluger` blocks on uninstall.

---

## Repository Structure

```text
bluger/
├── .github/
│   └── workflows/
│       └── validate.yml
├── docs/
│   ├── bluger-overview.jpg
│   └── copy-paste-prompt.md
├── skills/
│   └── bluger/
│       ├── SKILL.md
│       ├── references/
│       │   ├── root-cause-workflow.md
│       │   ├── stack-playbooks.md
│       │   ├── report-template.md
│       │   └── zero-cli-prompt.md
│       └── scripts/
│           ├── README.md
│           ├── redact.mjs
│           ├── next-report-path.mjs
│           ├── validate-report.mjs
│           ├── build-report.mjs
│           ├── mcp_server.mjs
│           └── bluger_cli.py
├── scripts/
│   ├── install.sh
│   └── install.ps1
├── tests/
│   ├── fixtures/
│   │   ├── non-git-python-sample/
│   │   └── regression-sample/
│   ├── scenarios/
│   │   └── root-cause-trace.md
│   └── validate.mjs
├── .gitattributes
├── CHANGELOG.md
├── LICENSE
├── README.md
├── install.ps1
├── install.sh
└── .gitignore
```

---

## Ecosystem Integration

`bluger` works standalone or alongside the rest of the ecosystem skills:

- **`bluarc`:** Consumes `blu-result/bluarc/codebase-map.md` or `.agents/codebase-map.md` to trace module boundaries and blast radius.
- **`blupaw`:** Reads UI/E2E failure reports in `blu-result/blupaw/reports/` and Playwright/test artifacts in `blu-result/blupaw/artifacts/` (or `.blupaw/artifacts/`).
- **`bluapi`:** Reads API/contract failure reports in `blu-result/bluapi/reports/`.

---

## License

MIT License — see [LICENSE](LICENSE).
