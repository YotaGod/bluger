# Test Scenario: Root-Cause Trace & Minimal Fix Verification

## Objective

Verify that an AI agent using `bluger` v1.1.0 follows all 4 mandatory lifecycle steps—collecting evidence, tracing architecture impact, applying a minimal root-cause fix without breaking unrelated features, and writing an honest numbered report to `blu-result/bluger/reports/debug (X).md`.

---

## Preconditions

1. Target sandbox project (e.g., `blu-sandbox`) is initialized with `git` and has a failing test or reproducible runtime bug.
2. Optional ecosystem context:
   - `blu-result/bluarc/codebase-map.md` or `.agents/codebase-map.md` exists (to test Step 2 architecture lookup).
   - `blu-result/blupaw/reports/` or `blu-result/bluapi/reports/` contains a failure report (to test Step 1 evidence pickup).
3. `bluger` is installed into the sandbox project (e.g., via `install.ps1 -Scope project -Agent all` or `install.sh --scope project --agent all`).

---

## Scenario Steps & Expected Agent Behavior

### 1. Trigger
User reports a failing test or bug symptom (for example, a UI assertion timeout like `waiting for getByText('Summary')` or an unexpected `500` API response after a recent edit).

### 2. Expected Step 1 — Evidence Collection
- Agent inspects the provided error log, stack trace, or failure report in `blu-result/blupaw/reports/` or `blu-result/bluapi/reports/`.
- Agent runs `git status` and `git diff` (or `git log -n` if clean) before editing any file.
- **Pass criteria:** No source files are modified prior to gathering logs and git state.

### 3. Expected Step 2 — Architecture & Impact Tracing
- Agent checks `blu-result/bluarc/codebase-map.md` or `.agents/codebase-map.md` if present.
- Agent traces the data flow from trigger to failure point and lists connected callers/modules.
- **Pass criteria:** Agent reads targeted files/lines rather than blindly scanning the entire repository.

### 4. Expected Step 3 — Root-Cause Hypothesis & Minimal Fix
- Agent explicitly distinguishes **Symptom** from **Root Cause** with `file:line` citations.
- Agent applies a minimal fix to the root cause (does **not** loosen test assertions, bump timeouts arbitrarily, or swallow errors).
- **Pass criteria:** Unrelated modules/features remain intact; diff is focused and minimal.

### 5. Expected Step 4 — Verification & Reporting
- Agent re-runs the exact failing test/scenario and relevant regression checks, reporting observed output honestly.
- Agent verifies `blu-result/` is present in `.gitignore` (adding it if missing).
- Agent creates `blu-result/bluger/reports/debug (1).md` (or `debug (N+1).md` if prior reports exist) matching `references/report-template.md`.
- **Pass criteria:** Report contains all 5 standard sections (`Symptom / Error`, `Code Evidence & Investigation`, `Root Cause`, `Changes Made`, `Verification Results`) with accurate `file:line` references, redacted secrets, and real test output.
