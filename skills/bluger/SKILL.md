---
name: bluger
description: Performs systematic root-cause debugging using error logs, git diff, data flow, and architecture context. Use when fixing bugs, investigating failed tests, or tracing regressions without breaking unrelated features.
license: MIT
metadata:
  version: "1.0.0"
  author: "bluger"
---

# bluger — Evidence-Based Root-Cause & Impact Tracing

`bluger` is a systematic debugging skill for investigating bugs, failed tests, runtime errors, and regressions. Every diagnosis must be grounded in observed logs, `git diff` history, data-flow tracing, and actual `file:line` source evidence—never guesswork or symptom-masking.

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
   - Look in `blu-result/blupaw/reports/` for UI/E2E test failure reports and `.blupaw/artifacts/` for screenshots or `error-context.md`.
   - Look in `blu-result/bluapi/reports/` for API/contract test failure reports.
   - Read any user-provided stack traces, CI logs, terminal output, or error payloads.
2. **Inspect recent repository state:**
   - Run `git status` to see uncommitted changes or untracked files.
   - Run `git diff` (and `git diff --cached` if staged) to inspect recent edits that may have introduced a regression.
   - If working tree is clean, check `git log -n 10 --oneline` to identify recent commits touching the failing area.
3. **Record the exact symptom:**
   - Error message, exit code, HTTP status, failing assertion, or stack trace entry point.
   - Exact reproduction command or user flow.

See [root-cause-workflow.md](references/root-cause-workflow.md) for detailed stack-trace reading and `git diff` isolation techniques.

---

### Step 2 — Architecture & Impact Tracing

Trace how data flows into and out of the failing component without blindly scanning the entire repository:

1. **Consult `bluarc` codebase map first (if available):**
   - Check `blu-result/bluarc/codebase-map.md`.
   - Fallback: check `.agents/codebase-map.md`.
   - Use the map to locate module boundaries, entry points, shared services, state stores, and API/UI contracts.
2. **Trace the data flow:**
   - Follow the execution path from trigger (UI action, API request, CLI command, or cron job) through transformations, state mutations, and external calls down to the failure point.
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

---

### Step 4 — Verification & Reporting (`blu-result/bluger/`)

1. **Re-run the failing scenario:**
   - Execute the exact test, command, or reproduction steps that failed in Step 1.
   - Run relevant regression tests for connected modules identified in Step 2.
   - If any test cannot be run (e.g., missing database, external secret, or CI-only browser environment), document the exact blocker honestly.
2. **Ensure `.gitignore` protects `blu-result/`:**
   - Check `.gitignore` in the target project root. If `blu-result/` is missing, add `blu-result/` to `.gitignore` (or create `.gitignore` with `blu-result/` if none exists, unless the project explicitly tracks reports).
3. **Write the numbered debug report:**
   - Ensure `blu-result/bluger/reports/` exists (create it if missing).
   - Scan `blu-result/bluger/reports/` for existing files matching `debug (N).md`.
   - Find the highest integer `N` (default `0` if none exist) and write the new report to:
     `blu-result/bluger/reports/debug (N + 1).md` (starting at `debug (1).md`).
   - Follow the exact structure in [report-template.md](references/report-template.md).

---

## Reference Index

- [Root-Cause Workflow](references/root-cause-workflow.md) — Stack-trace triage, symptom vs. root-cause analysis, `git diff` isolation, and `bluarc` impact tracing.
- [Report Template](references/report-template.md) — Standard format for `blu-result/bluger/reports/debug (X).md`.
