# Root-Cause Debugging Workflow

Use this guide during **Step 1 (Evidence Collection)**, **Step 2 (Architecture & Impact Tracing)**, and **Step 3 (Root-Cause Hypothesis & Minimal Fix)** to avoid trial-and-error edits.

---

## 1. Reading Stack Traces & Compiler Errors Across Languages

1. **Know where the root error lives by language:**
   - **First-Error-First (Compilers & Static Types — Rust, TypeScript, Go, C/C++, Swift):** Fix **error #1** at the top of the output; subsequent errors are frequently cascading noise.
   - **Bottom-Up / Deepest Cause (Python, Java, Kotlin, C#):** In Python, read the **bottom frame** first and walk upward to the first application-owned file. In Java/Kotlin/C#, jump to the **deepest `Caused by:`** or `InnerException` block.
   - **First Application-Owned Frame (JS/Node, PHP, Ruby, Flutter/Dart, Go panics):** Ignore `node_modules/`, `site-packages/`, vendor/framework wrappers until you reach the first line owned by the repository.
   - Record the exact `file:line` and function/symbol name.
2. **Read async & promise chains:**
   - For async/promise or Future failures, trace where the rejected value, HTTP failure, or missing state originated—not only where `await` threw.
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

## 3. Isolating Regressions via `git diff` & Reproduction Runners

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
   - Identify the last known-good commit or tag and inspect `git diff <good>..HEAD -- <affected-paths>`.
   - If the regression window spans many commits and a deterministic reproduction command exists, use `git bisect` to pinpoint the exact introducing commit.

### Cross-Language Reproduction & Test Runner Matrix

| Ecosystem | Standard Verification / Reproduction Command |
| :--- | :--- |
| **JS / TS (Node, Vitest, Jest, Bun)** | `npm test -- <file>`, `npx vitest run <file>`, `bun test <file>` |
| **Python** | `pytest <test_file>::<test_name> -v`, `uv run pytest`, `python -m unittest` |
| **Rust** | `cargo test <test_name> -- --nocapture`, `cargo check` |
| **Go** | `go test -v ./path/to/pkg -run TestName` |
| **PHP / Laravel** | `php artisan test --filter=TestName` or `./vendor/bin/phpunit` |
| **Dart / Flutter** | `flutter test test/file_test.dart` or `dart test` |
| **Java / Kotlin (JVM)** | `./gradlew test --tests "*.MyTest"` or `mvn test -Dtest=MyTest` |
| **C# / .NET** | `dotnet test --filter FullyQualifiedName~MyTest` |
| **Ruby / Rails** | `bundle exec rspec spec/path_spec.rb:LINE` or `bin/rails test` |
| **Elixir** | `mix test test/my_test.exs:LINE` |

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
4. **Handle stale `bluarc` maps:**
   - If `git diff --name-only` or `git status` shows files created/renamed after `codebase-map.md` was generated, run targeted symbol searches (`rg`/`grep`) for imports and callers of the changed module so newly added paths are not overlooked.

---

## 5. CI-Only Failures, Environment Drift & Shared-State Flakiness

When a failure reproduces in CI (or another environment) but passes locally:

1. **Filesystem & OS differences:**
   - Check case-sensitive imports (`./UserCard` vs `./userCard` passes on Windows/macOS, fails on Linux CI).
   - Check path separators (`\` vs `/`) and line endings (`CRLF` vs `LF` in shell scripts).
2. **Environment & viewport drift:**
   - Compare runtime versions, missing `.env` defaults, timezone/locale assumptions, and mobile/headless viewport dimensions (e.g., `375x812` hiding desktop-only buttons).
3. **Shared-state / order-dependent tests:**
   - If a test passes in isolation but fails in the full suite, inspect global singletons, uncleaned DB rows, mocked timers, or leftover `localStorage`/cookie state from earlier tests.

---

## 6. Vibe-Coder Input Triage (Screenshots, Console Snippets & Short Prompts)

When the user provides non-standard inputs (a UI screenshot, a 1-line browser console error, or *"the Save button does nothing"*):

1. **Extract concrete anchors first:**
   - From a **screenshot**: read visible route/URL, component text, HTTP status badges, or toast messages.
   - From a **short prompt**: locate the UI text/label or route name in the codebase to find the event handler (`onClick`, `onSubmit`, form action).
2. **Trace the full round-trip:**
   - UI handler -> client validation -> API request / server action -> database / external service -> response/state update.
   - Never assume the bug is only in the frontend without checking the network response or server log.

---

## 7. Escalation & Safety Guardrails

Stop and ask the user before applying a fix if the root cause requires:
- Destructive database schema/data changes or production state mutations.
- Breaking changes to a public API contract or external webhook schema.
- Weakening authentication, authorization, CSRF/CORS, or input-validation boundaries.
- Rotating or provisioning missing secrets/credentials.
