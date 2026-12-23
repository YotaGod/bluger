# bluger

**Evidence-Based Root-Cause & Impact Tracing Skill for AI Coding Agents**

`bluger` (`v1.1.0`) is an [Agent Skills Open Standard](https://agentskills.io/) skill that guides AI coding agents (Codex, Claude Code, Antigravity, Cursor, Windsurf, GitHub Copilot, Cline/Roo Code, Gemini CLI, OpenCode, and browser builders like Lovable, Bolt.new, v0, and Replit) through systematic root-cause debugging across **all programming languages**—grounding every diagnosis in error logs, `git diff` (or non-git recent file context), data flow, and architecture context rather than guesswork or symptom-masking.

---

## Why `bluger`?

Ad-hoc debugging often leads to trial-and-error edits, loosened assertions, inflated timeouts, or regressions in unrelated modules. `bluger` enforces a strict 4-step lifecycle:

1. **Evidence Collection:** Gather compiler errors, stack traces, and existing ecosystem test reports (`blu-result/blupaw/reports/`, `blu-result/bluapi/reports/`), then inspect `git status`/`git diff` (or non-git recent files).
2. **Architecture & Impact Tracing:** Read `blu-result/bluarc/codebase-map.md` (or `.agents/codebase-map.md`) to trace data flow and connected modules without blindly scanning the entire repository.
3. **Root-Cause Hypothesis & Minimal Fix:** Separate *symptom* from *root cause* using exact `file:line` evidence, then apply a minimal, targeted fix that preserves unrelated features.
4. **Verification & Reporting:** Re-run the failing scenario honestly, ensure `blu-result/` is listed in `.gitignore`, redact secrets, and write a numbered report to `blu-result/bluger/reports/debug (X).md`.

---

## Installation

### Linux / macOS (Bash)

```bash
# Global install for all supported agents
curl -fsSL https://raw.githubusercontent.com/YotaGod/bluger/main/install.sh | bash

# Project-scoped install (auto-detects IDEs in repo + installs universal .agents skill)
curl -fsSL https://raw.githubusercontent.com/YotaGod/bluger/main/install.sh | bash -s -- --scope project

# Install for ALL supported IDEs & generate all native rule files at once
./install.sh --scope project --agent all

# Upgrade existing installation
./install.sh --scope global --upgrade
```

### Windows (PowerShell)

```powershell
# Global install for all supported agents (iex-safe)
irm https://raw.githubusercontent.com/YotaGod/bluger/main/install.ps1 | iex

# Project-scoped install (auto-detects IDEs in repo + installs universal .agents skill)
.\install.ps1 -Scope project -Agent all

# Install for ALL supported IDEs & generate all native rule files at once
.\install.ps1 -Scope project -Agent all

# Upgrade existing installation
.\install.ps1 -Scope global -Upgrade
```

### Zero-CLI / Browser Builders (Lovable, Bolt.new, v0, Replit, Chat)

No terminal, Node.js, or Python needed: copy the universal custom instruction block from [zero-cli-prompt.md](skills/bluger/references/zero-cli-prompt.md).

### Optional MCP Server (Cursor, Claude Code, Windsurf, Cline, Antigravity)

Run either the Node.js or pure-stdlib Python stdio MCP server:

```bash
node skills/bluger/scripts/mcp_server.mjs .
# or
python skills/bluger/scripts/bluger_cli.py mcp --path .
```

### Installer Options

| Flag (Bash) | Parameter (PowerShell) | Description |
|---|---|---|
| `--scope <project\|global>` | `-Scope <project\|global>` | Install into current project or user home (default: `global`) |
| `--agent <all\|codex\|claude\|antigravity\|cursor\|windsurf\|copilot\|cline\|roo\|gemini\|opencode\|universal>` | `-Agent <...>` | Target AI agent/IDE (`universal` = `.agents`, `all` = all supported IDEs) |
| `--target <dir>` | `-Target <dir>` | Install into a custom target directory (overrides `--agent`) |
| `--dry-run` | `-DryRun` | Show planned actions without writing files |
| `--upgrade` | `-Upgrade` | Overwrite existing `bluger` skill files |
| `--uninstall` | `-Uninstall` | Remove installed `bluger` skill files and synced blocks |
| `--help` | `-Help` | Show help message |

---

## Repository Structure

```text
bluger/
├── .github/
│   └── workflows/
│       └── validate.yml
├── docs/
│   └── copy-paste-prompt.md
├── install.sh
├── install.ps1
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
