# Debug Report Template (`blu-result/bluger/reports/debug (X).md`)

Save every completed debugging report to `blu-result/bluger/reports/debug (X).md`, where `X` is `max(existing N) + 1` (starting at `1`).

Use the following structure without omitting required sections:

```markdown
# Debug Report #X — <Short Descriptive Title>

- **Date:** YYYY-MM-DD HH:MM (Local)
- **Target Project / Module:** `<project-name>` / `<module-or-route>`
- **Trigger / Source:** <e.g., Failed Playwright test, CI log, bluapi report, user bug report>
- **Status:** <Resolved & Verified | Partially Verified | Blocked / Not Executed>

---

## 1. Gejala / Error (Symptom)

- **Error / Failure Message:**
  ```text
  <Exact error message, status code, or failing assertion>
  ```
- **Reproduction Command / Flow:**
  `<exact command or steps>`
- **Related Reports / Artifacts Checked:**
  - `<e.g., blu-result/blupaw/reports/..., blu-result/bluapi/reports/..., or "None">`

---

## 2. Bukti Kode & Investigasi (Code Evidence & Investigation)

- **Git Context (`git status` / `git diff` / `git log`):**
  - `<Summary of relevant uncommitted changes or recent commits>`
- **Architecture & Impact Trace (`bluarc`):**
  - **Map Used:** `<blu-result/bluarc/codebase-map.md | .agents/codebase-map.md | Not available (traced manually)>`
  - **Data Flow:** `<Trigger> -> <Handler/Service> -> <Failing Point>`
  - **Connected Modules / Blast Radius:** `<List of callers/dependents checked>`
- **Code Evidence (`file:line`):**
  - `path/to/file.ext:123` — `<What the code actually does at this line>`
  - `path/to/caller.ext:45` — `<How caller/data enters this path>`

---

## 3. Akar Masalah (Root Cause)

- **Symptom:** `<What failed visibly>`
- **Root Cause:** `<Exact underlying defect explaining why the failure occurred, backed by the code evidence above>`

---

## 4. Perubahan yang Dilakukan (Changes Made)

- `path/to/file.ext` (`L120-L132`): `<Minimal fix applied and why it does not break connected modules>`
- `.gitignore`: `<Confirmed blu-result/ is ignored | Added blu-result/>`

---

## 5. Hasil Verifikasi (Verification Results)

- **Re-run of Failing Scenario:**
  - Command: `<exact command run>`
  - Result: `<PASS / FAIL / NOT RUN (exact reason)>`
  - Output Summary: `<Observed counts, exit code, or output snippet>`
- **Regression / Connected Module Checks:**
  - Command: `<exact command run or "None run (reason)">`
  - Result: `<PASS / FAIL / NOT RUN>`
```
