# bluger

**Evidence-Based Root-Cause & Impact Tracing Skill for AI Coding Agents**

`bluger` (`v1.0.0`) is an [Agent Skills Open Standard](https://agentskills.io/) skill that guides AI coding agents (Codex, Claude Code, Antigravity, OpenCode, and Universal `.agents`) through systematic root-cause debugging—grounding every diagnosis in error logs, `git diff`, data flow, and architecture context rather than guesswork or symptom-masking.

---

## Why `bluger`?

Ad-hoc debugging often leads to trial-and-error edits, loosened assertions, inflated timeouts, or regressions in unrelated modules. `bluger` enforces a strict 4-step lifecycle:

1. **Evidence Collection:** Gather stack traces, error logs, and existing ecosystem test reports (`blu-result/blupaw/reports/`, `blu-result/bluapi/reports/`), then inspect `git status` and `git diff` for recent regressions.
2. **Architecture & Impact Tracing:** Read `blu-result/bluarc/codebase-map.md` (or `.agents/codebase-map.md`) to trace data flow and connected modules without blindly scanning the entire repository.
3. **Root-Cause Hypothesis & Minimal Fix:** Separate *symptom* from *root cause* using exact `file:line` evidence, then apply a minimal, targeted fix that preserves unrelated features.
4. **Verification & Reporting:** Re-run the failing scenario honestly, ensure `blu-result/` is listed in `.gitignore`, and write a numbered report to `blu-result/bluger/reports/debug (X).md`.

---

## Installation

### Linux / macOS (Bash)

```bash
# Global install for all supported agents
curl -fsSL https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.sh | bash

# Project-scoped install for a specific agent
./scripts/install.sh --scope project --agent antigravity

# Preview planned changes without writing files
./scripts/install.sh --scope project --agent all --dry-run

# Upgrade existing installation
./scripts/install.sh --scope global --upgrade
```

### Windows (PowerShell)

```powershell
# Global install for all supported agents
irm https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.ps1 | iex

# Project-scoped install for a specific agent
.\scripts\install.ps1 -Scope project -Agent codex

# Preview planned changes without writing files
.\scripts\install.ps1 -Scope project -Agent all -DryRun

# Upgrade existing installation
.\scripts\install.ps1 -Scope global -Upgrade
```

### Installer Options

| Flag (Bash) | Parameter (PowerShell) | Description |
|---|---|---|
| `--scope <project\|global>` | `-Scope <project\|global>` | Install into current project or user home (default: `global`) |
| `--agent <all\|codex\|claude\|antigravity\|opencode\|universal>` | `-Agent <...>` | Target AI agent directory (default: `all`) |
| `--target <dir>` | `-Target <dir>` | Install into a custom target directory (overrides `--agent`) |
| `--dry-run` | `-DryRun` | Show planned actions without writing files |
| `--upgrade` | `-Upgrade` | Overwrite existing `bluger` skill files |
| `--uninstall` | `-Uninstall` | Remove installed `bluger` skill files |
| `--help` | `-Help` | Show help message |

---

## Repository Structure

```text
bluger/
├── skills/
│   └── bluger/
│       ├── SKILL.md
│       └── references/
│           ├── root-cause-workflow.md
│           └── report-template.md
├── scripts/
│   ├── install.sh
│   └── install.ps1
├── tests/
│   └── scenarios/
│       └── root-cause-trace.md
├── CHANGELOG.md
├── LICENSE
├── README.md
└── .gitignore
```

---

## Ecosystem Integration

`bluger` works standalone or alongside the rest of the `blublu` skill ecosystem:

- **`bluarc`:** Consumes `blu-result/bluarc/codebase-map.md` or `.agents/codebase-map.md` to trace module boundaries and blast radius.
- **`blupaw`:** Reads UI/E2E failure reports in `blu-result/blupaw/reports/` and Playwright artifacts in `.blupaw/artifacts/`.
- **`bluapi`:** Reads API/contract failure reports in `blu-result/bluapi/reports/`.

---

## License

MIT License — see [LICENSE](LICENSE).
