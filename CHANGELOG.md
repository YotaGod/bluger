# Changelog

All notable changes to `bluger` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-23

### Added
- **Report Builder CLI (`skills/bluger/scripts/build-report.mjs`) & Scripts Guide (`scripts/README.md`):** Enables any language/ecosystem to generate, redact, number (`debug (N + 1).md`), and validate debug reports in one command.
- **Vibe-Coder & Multi-Language Playbooks (`references/stack-playbooks.md`, `references/root-cause-workflow.md`):** Added debugging playbooks for Java/Kotlin (Spring Boot/Ktor), C#/.NET (ASP.NET Core DI/EF Core), Ruby/Rails, Next.js Server Actions (`NEXT_REDIRECT`, Next 15 async `cookies()`), tRPC, AI SDK/LLM SSE streaming, webhook raw-body HMAC, Go race detection, Rust backtraces/Tokio, plus Bash/PowerShell/Python Non-Git recent-file inspection commands.
- **Cline Agent Preset (`scripts/install.sh`, `scripts/install.ps1`):** Added `--agent cline` / `-Agent cline` (`.cline/skills/bluger` & `~/.cline/skills/bluger`) with dynamic `AGENTS.md` sync.

### Fixed
- **Strict `file:line` & Status Validation (`skills/bluger/scripts/validate-report.mjs`):** Rejected false-positive timestamps (`11:00`) and URL ports (`localhost:3000`) when no source `file:line` exists, enforced consistency between `Status: Resolved & Verified` and `Verification Results`, and expanded leak detection to AI/Cloud keys, PEM keys, and raw Bearer tokens.
- **Comprehensive Secret Redaction (`skills/bluger/scripts/redact.mjs`):** Added redaction for headers (`x-api-key`, `cookie`, `set-cookie`, `x-csrf-token`), escaped/single-quoted/nested JSON secrets, query parameters, AI/Supabase/AWS keys (`AIza`, `sk-`, `sbp_`, `AKIA`), PEM keys, `@`-safe URL credentials, and Windows `pathToFileURL` CLI entrypoint guards across all scripts.
- **CI, Tests & Repo Hygiene:** Updated `.gitignore` (`__pycache__/`, `*.pyc`, `node_modules/`), expanded `tests/validate.mjs` helper/link/version assertions, and added `shellcheck`, `PSScriptAnalyzer`, plus full Linux/Windows installer smoke tests to `.github/workflows/validate.yml`.

## [1.0.0] - 2026-12-23

### Added
- `skills/bluger/SKILL.md`: Core 4-step evidence-based debugging lifecycle (Evidence Collection with non-git fallback, Architecture & Impact Tracing with stale-map check, Root-Cause Hypothesis & Minimal Fix with escalation guardrails, Verification & Reporting).
- `skills/bluger/references/root-cause-workflow.md`: Systematic guide for cross-language stack-trace triage, vibe-coder input/environment triage (Bolt, Lovable, v0, Replit, Cursor, Windsurf, Antigravity), symptom vs. root-cause separation, `git diff` regression isolation, CI-vs-local drift, and `bluarc` impact tracing.
- `skills/bluger/references/stack-playbooks.md`: Lazy-section multi-language and vibe-coder stack playbooks (JS/TS/Bun/Deno, Python Web/AI/Desktop, Supabase/Firebase/Clerk/Stripe, Flutter/RN/Capacitor/Electron/Tauri, Go/Rust/Laravel/Rails/Java/.NET, Cloud/Docker/CI, plus Universal Fallback).
- `skills/bluger/references/report-template.md`: Standardized English-headed report format for `blu-result/bluger/reports/debug (X).md` (with prose matching the user's language).
- `skills/bluger/scripts/`: Optional Node.js helper scripts (`redact.mjs`, `next-report-path.mjs`, `validate-report.mjs`) with runtime-agnostic fallback instructions.
- `scripts/install.sh` and `scripts/install.ps1`: Cross-platform installers supporting `codex`, `claude`, `antigravity`, `cursor`, `windsurf`, `copilot`, `opencode`, and `universal`, plus `--scope`, `--target`, `--dry-run`, `--upgrade`, `--uninstall`, `--help`, and `AGENTS.md`/`CLAUDE.md`/`.github/copilot-instructions.md` sync.
- `tests/scenarios/root-cause-trace.md`, `tests/fixtures/regression-sample/`, `tests/fixtures/non-git-python-sample/`, and `tests/validate.mjs`: End-to-end validation scenario, multi-stack/non-git fixtures, and automated validation suite.
- `.gitattributes` and `.github/workflows/validate.yml`: Line-ending normalization and CI validation workflow.
