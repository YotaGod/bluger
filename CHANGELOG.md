# Changelog

All notable changes to `bluger` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-23

### Added
- **Universal Multi-Language Playbooks & Workflow**:
  - Expanded `skills/bluger/references/stack-playbooks.md` to 12 sections covering JS/TS (Next.js Server Actions `NEXT_REDIRECT`, `cookies()` async, `tRPC`, Webhook raw-body HMAC), Serverless/Edge (Workers/Bun/Deno/Lambda), Python, AI/LLM/RAG apps, BaaS/SQL, Mobile/Desktop (Flutter/RN/Swift/Kotlin/Tauri/Electron), Go/Rust/PHP, JVM/.NET, Ruby/Elixir, C/C++/Game Engines (Unity/Godot/Luau), Cloud/Docker/CI, and §12 Universal / Unlisted Language Fallback.
  - Updated `skills/bluger/references/root-cause-workflow.md` with cross-language error orientation (First-Error-First vs Bottom-Up vs Deepest `Caused by:`), Non-Git recent-file inspection commands (Bash/PowerShell/Python), and a cross-language test runner reproduction matrix.
- **Dual-Runtime Helpers, Report Builder & Stdio MCP Server**:
  - Added `skills/bluger/scripts/bluger_cli.py` (pure-stdlib Python 3 parity CLI + MCP server for non-Node environments).
  - Added `skills/bluger/scripts/mcp_server.mjs` (Node.js stdio MCP server exposing `bluger_next_report_path`, `bluger_redact`, `bluger_validate_report`, `bluger_collect_context`).
  - Added `skills/bluger/scripts/build-report.mjs` and `skills/bluger/scripts/README.md` for single-command multi-language report generation, redaction, and validation.
- **Zero-CLI & Multi-IDE Support**:
  - Added `skills/bluger/references/zero-cli-prompt.md` and `docs/copy-paste-prompt.md` for Lovable, Bolt.new, v0, Replit Agent, ChatGPT, and Claude Web.
  - Wrapped `scripts/install.ps1` in `Install-Bluger` for `irm ... | iex` safety, added smart project auto-detection + `cline`, `gemini`, `every` in `scripts/install.sh` and `scripts/install.ps1`, and synced `.cursor/rules/bluger.mdc`, `.windsurfrules`, `.clinerules`, `GEMINI.md`, `.github/copilot-instructions.md`, `CLAUDE.md`, and `AGENTS.md`.

### Fixed
- Tightened `file:line` validation and added `Status: Resolved & Verified` vs `Verification Results` consistency checks in `validate-report.mjs` and `bluger_cli.py` (preventing false positives from timestamps like `11:00` or URLs like `http://localhost:3000`).
- Expanded secret redaction in `redact.mjs` and `bluger_cli.py` for OpenAI, Anthropic, Google/Gemini `AIza`, Supabase `sbp_`, AWS `AKIA`, Slack, Stripe webhooks, PEM private keys, and URL query tokens.
- Fixed Bash `set -euo pipefail` compound-command abort in `scripts/install.sh` (`sync_all_project_instructions` / `collect_installed_agents_md_paths`) and aligned both installers' `FILES` lists with all 12 files in `skills/bluger/`.
- Updated `.gitignore` (`__pycache__/`, `*.pyc`, `node_modules/`), expanded `tests/validate.mjs`, and added `shellcheck`, `PSScriptAnalyzer`, and multi-agent smoke tests to `.github/workflows/validate.yml`.

## [1.0.0] - 2026-12-23

### Added
- `skills/bluger/SKILL.md`: Core 4-step evidence-based debugging lifecycle (Evidence Collection with non-git fallback, Architecture & Impact Tracing with stale-map check, Root-Cause Hypothesis & Minimal Fix with escalation guardrails, Verification & Reporting).
- `skills/bluger/references/root-cause-workflow.md`: Systematic guide for stack-trace triage, vibe-coder input triage (screenshots/console/short prompts), symptom vs. root-cause analysis, `git diff` regression isolation, CI-vs-local drift, and `bluarc` impact tracing.
- `skills/bluger/references/stack-playbooks.md`: Initial multi-language and vibe-coder stack playbooks.
- `skills/bluger/references/report-template.md`: Standardized English-headed report format for `blu-result/bluger/reports/debug (X).md` (with prose matching the user's language).
- `skills/bluger/scripts/`: Optional Node.js helper scripts (`redact.mjs`, `next-report-path.mjs`, `validate-report.mjs`) with runtime-agnostic fallback instructions.
- `scripts/install.sh` and `scripts/install.ps1`: Cross-platform installers and instruction file sync.
- `tests/scenarios/root-cause-trace.md`, `tests/fixtures/regression-sample/`, `tests/fixtures/non-git-python-sample/`, and `tests/validate.mjs`: End-to-end validation scenario, multi-stack/non-git fixtures, and automated validation suite.
- `.gitattributes` and `.github/workflows/validate.yml`: Line-ending normalization and CI validation workflow.
