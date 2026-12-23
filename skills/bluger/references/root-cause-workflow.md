# Root-Cause Debugging Workflow

Use this guide during **Step 1 (Evidence Collection)**, **Step 2 (Architecture & Impact Tracing)**, and **Step 3 (Root-Cause Hypothesis & Minimal Fix)** to avoid trial-and-error edits.

---

## 1. Reading Stack Traces & Test Logs Systematically

1. **Find the first application-owned frame:**
   - Ignore framework/runtime internals (`node_modules/`, Python `site-packages/`, test-runner wrappers) until you locate the first frame inside project source code.
   - Record the exact `file:line:column` and function name.
2. **Read the cause chain, not just the top message:**
   - Check `Caused by:`, `AggregateError`, or nested exception causes.
   - For async/promise failures, trace where the rejected value or missing state originated—not only where `await` threw.
3. **For UI / E2E failures (e.g., Playwright / `blupaw`):**
   - Inspect the call log (`waiting for ...`, `toBeVisible()`, `toHaveText()`), screenshot, and `error-context.md` (or `blu-result/blupaw/reports/`).
   - Ask *why* the element was missing or disabled: Did an API call return 4xx/5xx? Did a state hook fail to update? Did a CSS/responsive breakpoint hide the control? Did an auth token expire?
   - Never "fix" a missing element by simply increasing the timeout unless timing is genuinely the proven root cause.
4. **For API / backend failures (e.g., `bluapi`):**
   - Check `blu-result/bluapi/reports/` for failing status codes, schema mismatches, or auth/ownership regressions.
   - Compare expected vs. actual request payload, headers, middleware order, and database query/validation logic.

---

## 2. Symptom vs. Root Cause

Always distinguish what broke visibly from why it broke:

| Symptom (Observed Failure) | Common Mistaken "Fix" | Actual Root Cause Example |
|---|---|---|
| `TimeoutError: waiting for getByText('Summary')` | Increase timeout from `7000ms` to `30000ms` | Backend `/api/summary` threw 500 on null field, so UI stayed in loading/error state |
| `TypeError: Cannot read properties of undefined (reading 'id')` | Add `user?.id` everywhere without checking | Auth middleware skipped populating `req.user` on a newly added route |
| `403 Forbidden` on valid user request | Bypass permission check in test | Role/ownership check compared string ID against numeric ID (`"42" !== 42`) |
| Test passes locally, fails in CI | Re-run CI until lucky | Case-sensitive filesystem import (`./UserCard` vs `./userCard`) or missing env default |

**Rule of thumb:** If your proposed fix only suppresses the error message or loosens the test expectation, you are treating the symptom, not the root cause.

---

## 3. Isolating Regressions via `git diff` & History

When something "used to work":

1. **Check uncommitted work first:**
   ```bash
   git status -sb
   git diff
   git diff --cached
   ```
2. **Inspect recent commits touching the failing module:**
   ```bash
   git log -n 10 --oneline -- <path/to/module>
   git show <commit-sha>
   ```
3. **Compare working vs. broken state for multi-commit regressions:**
   - Identify the last known-good commit or tag.
   - Use `git diff <good>..HEAD -- <affected-paths>` to narrow down changed assumptions (renamed keys, altered return types, removed guards, changed route paths).
   - If the regression window spans many commits and a deterministic reproduction command exists, use `git bisect` to pinpoint the exact introducing commit.

---

## 4. Impact Tracing with `bluarc` & Data-Flow Checks

Before editing a file:

1. **Read the architecture map (if present):**
   - `blu-result/bluarc/codebase-map.md` (primary)
   - `.agents/codebase-map.md` (fallback)
2. **Identify boundaries:**
   - Which modules call the target function or endpoint?
   - Which state stores, caches, or database tables does it mutate?
   - Are there frontend/backend or schema contracts that must stay in sync?
3. **Check blast radius before patching:**
   - Prefer fixing the defect inside the responsible module rather than changing a shared interface unless the interface itself is buggy.
   - If a shared interface must change, inspect every caller and update/verify them together.
