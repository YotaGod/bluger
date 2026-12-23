# bluger

**Evidence-Based Root-Cause & Impact Tracing Skill for AI Coding Agents**

`bluger` (`v1.1.0`) is an [Agent Skills Open Standard](https://agentskills.io/) skill that guides AI coding agents (**Codex, Claude Code, Antigravity, Cursor, Windsurf, GitHub Copilot, Cline, OpenCode, and Universal `.agents`**) through systematic root-cause debugging—grounding every diagnosis in error logs, `git diff` (or non-git recent file context), data flow, and architecture context rather than guesswork or symptom-masking.

---

## Why `bluger`?

Ad-hoc debugging often leads to trial-and-error edits, loosened assertions, inflated timeouts, or regressions in unrelated modules. `bluger` enforces a strict 4-step lifecycle:

1. **Evidence Collection:** Gather stack traces, error logs, and existing ecosystem test reports (`blu-result/blupaw/reports/`, `blu-result/bluapi/reports/`), then inspect `git status` and `git diff` for recent regressions.
2. **Architecture & Impact Tracing:** Read `blu-result/bluarc/codebase-map.md` (or `.agents/codebase-map.md`) to trace data flow and connected modules without blindly scanning the entire repository.
3. **Root-Cause Hypothesis & Minimal Fix:** Separate *symptom* from *root cause* using exact `file:line` evidence, then apply a minimal, targeted fix that preserves unrelated features.
4. **Verification & Reporting:** Re-run the failing scenario honestly, ensure `blu-result/` is listed in `.gitignore`, and write a numbered report to `blu-result/bluger/reports/debug (X).md`.

---

## Requirements

- **Linux / macOS:** `bash`, `curl`, `mktemp`
- **Windows:** PowerShell 5.1+ or PowerShell 7+ (Note: `install.ps1` preserves UTF-8 BOM vs. UTF-8 no-BOM on `AGENTS.md`/`CLAUDE.md`/`.github/copilot-instructions.md`)
- **Node.js `>=18` (Optional):** Required only if running the helper scripts (`redact.mjs`, `next-report-path.mjs`, `validate-report.mjs`, `build-report.mjs`). All debugging steps work runtime-agnostically across Python, Go, Rust, PHP, Java, C#, Ruby, and Dart/Flutter without Node.js.

---

## Supported Agents & Vibe-Coding Tools

| Agent / Tool | Project Scope (`--scope project`) | Global Scope (`--scope global`) |
|---|---|---|
| `codex` | `.codex/skills/bluger` | `~/.codex/skills/bluger` |
| `claude` | `.claude/skills/bluger` | `~/.claude/skills/bluger` |
| `antigravity` | `.agent/skills/bluger` | `~/.gemini/antigravity/skills/bluger` |
| `cursor` | `.cursor/skills/bluger` | `~/.cursor/skills/bluger` |
| `windsurf` | `.windsurf/skills/bluger` | `~/.codeium/windsurf/skills/bluger` |
| `copilot` | `.github/skills/bluger` | `~/.copilot/skills/bluger` |
| `cline` | `.cline/skills/bluger` | `~/.cline/skills/bluger` |
| `opencode` | `.opencode/skills/bluger` | `~/.config/opencode/skills/bluger` |
| `universal` (Roo Code, Amp, exported Bolt/Lovable/v0/Replit repos) | `.agents/skills/bluger` | `~/.agents/skills/bluger` |
| Custom (`--target` / `-Target`) | `<dir>` | `<dir>` |

Projects created in browser tools (**Bolt.new / Lovable / v0 / Replit**) can be exported or opened locally and inspected using the Non-Git workflow in `references/root-cause-workflow.md`.

---

## Installation

### Remote One-Liner (Global)

```bash
# Linux / macOS
curl -fsSL https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.sh | bash
```

```powershell
# Windows (PowerShell)
irm https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.ps1 | iex
```

### From a Local Clone

When installing into a project (`--scope project`), run the installer from **your target project's root directory** (or pass `--target <dir>` / `-Target <dir>`):

```bash
# 1. Clone bluger once
git clone https://github.com/YotaGod/bluger.git /tmp/bluger

# 2. Run from your target project root
cd /path/to/your-target-project
/tmp/bluger/scripts/install.sh --scope project --agent all --dry-run
/tmp/bluger/scripts/install.sh --scope project --agent cursor
```

```powershell
# Windows (PowerShell) — run from your target project root
cd C:\path\to\your-target-project
C:\path\to\bluger\scripts\install.ps1 -Scope project -Agent cursor
```

### Installer Options

| Flag (Bash) | Parameter (PowerShell) | Description |
|---|---|---|
| `--scope <project\|global>` | `-Scope <project\|global>` | Install into current project or user home (default: `global`) |
| `--agent <all\|codex\|claude\|antigravity\|cursor\|windsurf\|copilot\|cline\|opencode\|universal>` | `-Agent <...>` | Target AI agent directory (default: `all`) |
| `--target <dir>` | `-Target <dir>` | Install into a custom target directory (overrides `--agent`) |
| `--dry-run` | `-DryRun` | Show planned actions without writing files |
| `--upgrade` | `-Upgrade` | Overwrite existing `bluger` skill files and clean stale files |
| `--uninstall` | `-Uninstall` | Remove installed `bluger` skill files and clean synced blocks |
| `--help` | `-Help` | Show help message |

---

## Uninstall & Troubleshooting

```bash
# Linux / macOS (from target project root for --scope project)
/path/to/bluger/scripts/install.sh --scope project --agent all --uninstall

# Windows (PowerShell)
C:\path\to\bluger\scripts\install.ps1 -Scope project -Agent all -Uninstall
```

- **Ownership & Type Guard:** Both installers refuse to overwrite or delete regular files or non-empty directories lacking `SKILL.md` with `name: bluger`.
- **Instruction File Sync:** `--scope project` updates `AGENTS.md`, `CLAUDE.md`, and `.github/copilot-instructions.md` based on currently installed agents, and removes only `bluger` blocks on uninstall.

---

## Repository Structure

```text
bluger/
├── .github/
│   └── workflows/
│       └── validate.yml
├── skills/
│   └── bluger/
│       ├── SKILL.md
│       ├── references/
│       │   ├── root-cause-workflow.md
│       │   ├── stack-playbooks.md
│       │   └── report-template.md
│       └── scripts/
│           ├── README.md
│           ├── redact.mjs
│           ├── next-report-path.mjs
│           ├── validate-report.mjs
│           └── build-report.mjs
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

`bluger` works standalone or alongside the rest of the `blublu` skill ecosystem:

- **`bluarc`:** Consumes `blu-result/bluarc/codebase-map.md` or `.agents/codebase-map.md` to trace module boundaries and blast radius.
- **`blupaw`:** Reads UI/E2E failure reports in `blu-result/blupaw/reports/` and Playwright artifacts in `.blupaw/artifacts/`.
- **`bluapi`:** Reads API/contract failure reports in `blu-result/bluapi/reports/`.

---

## License

MIT License — see [LICENSE](LICENSE).
