# Debug Report Template (`blu-result/bluger/reports/debug (X).md`)

Save every completed debugging report to `blu-result/bluger/reports/debug (X).md`, where `X` is `max(existing N) + 1` (starting at `1`).

Keep the 5 standard section headings below so automated validators can check report structure; write the prose inside each section in the user's preferred language.

```markdown
# Debug Report #X — <Short Descriptive Title>

- **Date:** YYYY-MM-DD HH:MM (Local)
- **Target Project / Module:** `<project-name>` / `<module-or-route>`
- **Trigger / Source:** <e.g., Failed test, CI log, DevTools console, blupaw/bluapi report, user bug report>
- **Status:** <Resolved & Verified | Partially Verified | Blocked / Not Executed>

---

## 1. Symptom / Error

- **Error / Failure Message:**
  ```text
  <Exact redacted error message, status code, or failing assertion>
  ```
- **Reproduction Command / Flow:**
  `<exact command or steps>`
- **Related Reports / Artifacts Checked:**
  - `<e.g., blu-result/blupaw/reports/..., blu-result/bluapi/reports/..., or "None">`

---

## 2. Code Evidence & Investigation

- **Repository Context (`git status` / `git diff` or Non-Git recent files):**
  - `<Summary of relevant uncommitted changes, recent commits, or recently modified files>`
- **Architecture & Impact Trace (`bluarc`):**
  - **Map Used:** `<blu-result/bluarc/codebase-map.md | .agents/codebase-map.md | Not available (traced manually)>`
  - **Data Flow:** `<Trigger> -> <Handler/Service> -> <Failing Point>`
  - **Connected Modules / Blast Radius:** `<List of callers/dependents checked>`
- **Code Evidence (`file:line`):**
  - `path/to/file.ext:123` — `<What the code actually does at this line>`
  - `path/to/caller.ext:45` — `<How caller/data enters this path>`

---

## 3. Root Cause

| ID | Severity | Lokasi (`file:line`) | Ringkasan Akar Masalah |
|---|---|---|---|
| `BUG-01` | `<Critical \| High \| Medium \| Low>` | `path/to/file.ext:123` | `<Ringkasan singkat akar masalah>` |

- **Symptom:** `<What failed visibly>`
- **Root Cause:** `<Exact underlying defect explaining why the failure occurred, backed by the code evidence above>`

> **Severity Guide:** `Critical` = celah auth/403, kebocoran data, atau crash/korupsi data; `High` = fitur utama rusak/gagal; `Medium` = bug validasi atau edge case non-blocking; `Low` = UI/copy minor.

---

## 4. Changes Made

- `path/to/file.ext` (`L120-L132`): `<Minimal fix applied and why it does not break connected modules>`
- `.gitignore`: `<Confirmed blu-result/ is ignored | Added blu-result/>`

---

## 5. Verification Results

- **Re-run of Failing Scenario:**
  - Command: `<exact command run>`
  - Result: `<PASS / FAIL / NOT RUN (exact reason)>`
  - Output Summary: `<Observed counts, exit code, or output snippet>`
- **Regression / Connected Module Checks:**
  - Command: `<exact command run or "None run (reason)">`
  - Result: `<PASS / FAIL / NOT RUN>`
```
