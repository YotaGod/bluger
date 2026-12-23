---
name: bluger
description: Performs systematic root-cause debugging using error logs, git diff, data flow, and architecture context across any language or stack. Use when fixing bugs, investigating failed tests, or tracing regressions without breaking unrelated features.
license: MIT
metadata:
  version: "1.1.0"
  author: "bluger"
---

# bluger — Evidence-Based Root-Cause & Impact Tracing

`bluger` is a language-agnostic, systematic debugging skill for investigating bugs, failed tests, runtime errors, and regressions across any codebase or vibe-coder tool. Every diagnosis must be grounded in observed logs, `git diff` (or recent non-git files), data-flow tracing, and actual `file:line` source evidence—never guesswork or symptom-masking.

## Core Rules

1. **Evidence before edits:** Never modify source files until you have collected the failure evidence, traced the data flow, and identified the root cause with exact `file:line` references.
2. **Root cause over symptom:** Do not silence errors, relax test assertions, or bump timeouts blindly to make a red test turn green. Fix the underlying defect.
3. **Architecture-aware impact tracing:** Check existing architecture maps (`bluarc`) before scanning files broadly so you understand connected modules and avoid breaking unrelated features.
4. **Minimal, targeted changes:** Keep patches small, focused on the root cause, and respectful of existing contracts and callers.
5. **Honest verification:** Re-run the exact failing test or reproduction scenario after the fix. If a check cannot be executed in the current environment, state that explicitly—never claim unrun or failing checks passed.

---

## Mandatory Lifecycle

### Step 1 — Evidence Collection

Gather concrete failure signals before forming any hypothesis:

1. **Check ecosystem test reports (if present):**
   - Look in `blu-result/blupaw/reports/` for UI/E2E test failure reports and `blu-result/blupaw/artifacts/` (or `.blupaw/artifacts/`) for screenshots or `error-context.md`.
   - Look in `blu-result/bluapi/reports/` for API/contract test failure reports.
   - Read any user-provided stack traces, compiler errors, CI logs, terminal output, or screenshots.
2. **Inspect recent repository state (with Non-Git fallback):**
   - **If `.git` exists:** Run `git status` and `git diff` (and `git diff --cached` if staged) to inspect recent changes. If working tree is clean, check `git log -n 10 --oneline` to identify recent commits touching the failing area.
   - **If `.git` does NOT exist** (e.g., Bolt/Lovable/v0/Replit ZIP export or uninitialized folder): Inspect recently modified files (sorted by modification timestamp), package manifests/lockfiles, and `.env.example` / config files around the failing module.
3. **Record the exact symptom:**
   - Error message, exit code, HTTP status, failing assertion, or stack trace entry point.
   - Exact reproduction command or user flow.

See [root-cause-workflow.md](references/root-cause-workflow.md) for cross-language stack-trace reading, reproduction commands, and vibe-coder triage, and [stack-playbooks.md](references/stack-playbooks.md) for language/framework/cloud debugging playbooks (**Lazy Section Rule:** read only the section matching the detected stack, or §12 Universal Fallback if unlisted).

---

### Step 2 — Architecture & Impact Tracing

Trace how data flows into and out of the failing component without blindly scanning the entire repository:

1. **Consult `bluarc` codebase map first (if available):**
   - Check `blu-result/bluarc/codebase-map.md`.
   - Fallback: check `.agents/codebase-map.md`.
   - Use the map to locate module boundaries, entry points, shared services, state stores, and API/UI contracts.
   - **Stale-map check:** Cross-check `git status` and recent `git diff --name-only` against the map. If newly added files, routes, or callers are missing from `codebase-map.md`, trace them directly with targeted symbol search (`rg`/`grep`) rather than trusting an outdated map.
2. **Trace the data flow:**
   - Follow the execution path from trigger (UI action, API request, CLI command, mobile event, or cron job) through transformations, state mutations, and external calls down to the failure point.
   - Read only the relevant files and line ranges around the failing frame and its callers/callees.
3. **Map blast radius:**
   - Identify all callers, consumers, schemas, or tests that depend on the function, endpoint, or component you plan to modify.

---

### Step 3 — Root-Cause Hypothesis & Minimal Fix

1. **Formulate and verify the hypothesis:**
   - Clearly separate **Symptom** (what failed outwardly) from **Root Cause** (why the state/logic/contract broke).
   - Cite exact `file:line` evidence for every claim in your hypothesis.
2. **Apply a minimal, targeted fix:**
   - Fix the root cause at the earliest responsible boundary without altering unrelated behavior.
   - If a shared helper or contract is changed, verify every caller identified in Step 2 still satisfies its invariants.
   - Avoid broad refactors, unrelated formatting edits, or workarounds that hide the defect.
3. **Escalation & safety guardrails (stop and ask the user first):**
   - Do **not** apply destructive database migrations, alter production data, break public API contracts, or weaken authentication/authorization boundaries without explicit user confirmation.
   - If the root cause points to an external credential/secret rotation or an environment-only infrastructure blocker, report the evidence and stop rather than inventing workarounds.

---

### Step 4 — Verification & Reporting (`blu-result/bluger/`)

1. **Re-run the failing scenario:**
   - Execute the exact test, command, or reproduction steps that failed in Step 1.
   - Run relevant regression tests for connected modules identified in Step 2.
   - If any test cannot be run (e.g., missing database, external secret, or CI-only browser environment), document the exact blocker honestly.
2. **Ensure `.gitignore` protects `blu-result/`:**
   - Check `.gitignore` in the target project root. If `blu-result/` is missing, add `blu-result/` to `.gitignore` (or create `.gitignore` with `blu-result/` if none exists, unless the project explicitly tracks reports).
3. **Write and validate the numbered debug report:**
   - Ensure `blu-result/bluger/reports/` exists (create it if missing).
   - Resolve helper scripts relative to **this skill's directory** (`<skill-dir>/scripts/`), not the target project's root:
     - Determine `debug (N + 1).md`: run `node "<skill-dir>/scripts/next-report-path.mjs" .` (if Node.js is installed) or `python "<skill-dir>/scripts/bluger_cli.py" next-report-path .` (if Python 3 is installed), or generate & validate in one step with `node "<skill-dir>/scripts/build-report.mjs" --config debug-run.json`, or inspect `blu-result/bluger/reports/` manually.
   - Write the new report to `blu-result/bluger/reports/debug (N + 1).md` (starting at `debug (1).md`) using [report-template.md](references/report-template.md). Write report prose in the user's language while keeping the 5 standard section headings.
   - **Never save raw secrets:** Redact API keys, tokens, passwords, private keys, and connection strings from log snippets (`node "<skill-dir>/scripts/redact.mjs" "<report>" --in-place` or `python "<skill-dir>/scripts/bluger_cli.py" redact "<report>" --in-place`, or redact manually), then verify structure (`validate-report.mjs` or `bluger_cli.py validate-report`).

---

## Reference & Script Index

- [Root-Cause Workflow](references/root-cause-workflow.md) — Cross-language stack-trace triage, reproduction runner matrix, vibe-coder input triage, symptom vs. root-cause analysis, `git diff` isolation, CI-vs-local drift, and `bluarc` impact tracing.
- [Stack Playbooks](references/stack-playbooks.md) — 12 debugging playbooks covering JS/TS, Serverless/Edge, Python, AI/LLM/RAG, Supabase/SQL, Mobile/Desktop, Go/Rust/PHP, JVM/.NET, Ruby/Elixir, C/C++/Games, Cloud/Docker/CI, and Universal Fallback.
- [Report Template](references/report-template.md) — Standard format for `blu-result/bluger/reports/debug (X).md`.
- [Zero-CLI & Vibe-Coder Prompt](references/zero-cli-prompt.md) — Ready-to-paste instructions for Lovable, Bolt, v0, Replit, Cursor, Windsurf, Copilot, Cline, ChatGPT, and Claude Web without any CLI scripts.
- [`scripts/README.md`](scripts/README.md) — Guide for optional Node.js helpers (`redact.mjs`, `next-report-path.mjs`, `validate-report.mjs`, `build-report.mjs`, `mcp_server.mjs`).
- `scripts/bluger_cli.py` — Optional pure-stdlib Python 3 parity CLI & MCP server (for non-Node environments).
