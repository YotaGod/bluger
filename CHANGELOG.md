# Changelog

All notable changes to `bluger` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-23

### Added
- **Universal Multi-Language Playbooks & Workflow**:
  - Expanded `skills/bluger/references/stack-playbooks.md` to 12 sections (with a Lazy Section Rule) covering JS/TS, Serverless/Edge (Workers/Bun/Deno/Lambda), Python, AI/LLM/RAG apps, BaaS/SQL, Mobile/Desktop (Flutter/RN/Swift/Kotlin/Tauri/Electron), Go/Rust/PHP, JVM/.NET, Ruby/Elixir, C/C++/Game Engines (Unity/Godot/Luau), Cloud/Docker/CI, and §12 Universal / Unlisted Language Fallback.
  - Updated `skills/bluger/references/root-cause-workflow.md` with cross-language error orientation (First-Error-First vs Bottom-Up vs Deepest `Caused by:`) and a cross-language test runner reproduction matrix.
- **Dual-Runtime Helpers & Stdio MCP Server**:
  - Added `skills/bluger/scripts/bluger_cli.py` (pure-stdlib Python 3 parity CLI + MCP server for non-Node environments).
  - Added `skills/bluger/scripts/mcp_server.mjs` (Node.js stdio MCP server exposing `bluger_next_report_path`, `bluger_redact`, `bluger_validate_report`, `bluger_collect_context`).
- **Zero-CLI & Multi-IDE Support**:
  - Added `skills/bluger/references/zero-cli-prompt.md` for Lovable, Bolt.new, v0, Replit Agent, ChatGPT, and Claude Web.
  - Added root `install.ps1` and `install.sh` matching `scripts/install.*`, wrapped `install.ps1` in `Install-Bluger` for `irm ... | iex` safety, added smart project auto-detection + `cline`, `gemini`, `every`, and synced `.cursor/rules/bluger.mdc`, `.windsurfrules`, `.clinerules`, and `GEMINI.md`.

### Fixed
- Tightened `file:line` validation regex in `validate-report.mjs` so timestamps (`10:30`) and URLs (`http://localhost:3000`) do not produce false positives.
- Expanded secret redaction in `redact.mjs` and `bluger_cli.py` for OpenAI, Anthropic, Google/Gemini `AIza`, Supabase `sbp_`, AWS `AKIA`, Slack, Stripe webhooks, PEM private keys, and URL query tokens.
- Aligned `blupaw` artifact lookup in `SKILL.md` and `README.md` to `blu-result/blupaw/artifacts/` (with `.blupaw/artifacts/` fallback).
- Clarified `<skill-dir>/scripts/` resolution in `SKILL.md` so global installs never look for `scripts/` inside the target project root.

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
