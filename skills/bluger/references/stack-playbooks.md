# Stack Playbooks for Vibe Coders & Multi-Language Debugging

Use this reference during **Step 1 (Evidence Collection)** and **Step 2 (Architecture & Impact Tracing)** to diagnose failures across any language, runtime, mobile/game engine, or cloud stack.
**Lazy Section Rule:** Read **only** the section matching the detected stack (or §12 if unlisted) to keep context lean.

---

## 1. Next.js / React / Vite / Svelte / Astro / Tailwind (JS & TS)

- **Hydration Mismatch (`Hydration failed because the initial UI does not match...`):**
  - Check for non-deterministic values during SSR (`Date.now()`, `Math.random()`, `window`/`localStorage` read during initial render) or invalid HTML nesting (`<p>` inside `<p>`, `<button>` inside `<button>`).
  - Verify `"use client"` directives are present on components using React hooks (`useState`, `useEffect`) or browser APIs.
- **Next.js Server Actions, Async Request APIs & `tRPC` Traps:**
  - `redirect()` and `notFound()` throw Next.js control-flow errors (`NEXT_REDIRECT`); wrapping them inside `try { ... } catch` silently breaks navigation. Move them outside `try/catch` or rethrow control-flow errors.
  - Next.js 15+ makes `cookies()`, `headers()`, and `params` async (`await cookies()`); missing `await` yields `undefined` tokens.
  - In `tRPC`, check `TRPCError` codes (`UNAUTHORIZED` vs `BAD_REQUEST`) and verify `superjson` transformer parity between server and client.
- **Webhook Signature Failures (`Stripe` / `Clerk` / `GitHub`):**
  - HMAC signature checks require raw request bytes (`await req.text()` / `express.raw()`), never pre-parsed `await req.json()`.
- **Env Vars `undefined` in Browser:**
  - Next.js exposes only `NEXT_PUBLIC_*`; Vite exposes only `VITE_*`; Astro uses `PUBLIC_*`. Server-only secrets read in client bundles evaluate to `undefined`.
- **Stale Build / Dev Cache:**
  - If code edits appear ignored or module resolution errors contradict disk files, check `.next/`, `.svelte-kit/`, or `node_modules/.vite/` before assuming a logic bug.
- **CORS / Proxy Failures in Local Dev:**
  - Compare the browser origin (`localhost:3000` / `5173`) against backend `CORS` allowlists and `next.config` / `vite.config` proxy rewrites.

---

## 2. Node.js / Deno / Bun & Serverless / Edge (Workers, Vercel Edge, Lambda)

- **Edge Runtime Built-in Errors (`Module not found: Can't resolve 'fs' | 'crypto' | 'net'`):**
  - Cloudflare Workers and Vercel Edge lack Node built-ins unless explicitly polyfilled (`nodejs_compat` flag). Check if an imported SDK pulls in Node-only APIs.
- **Serverless Cold-Start / Connection Pool Exhaustion:**
  - Unclosed DB pools per invocation exhaust Postgres connection slots. Verify singleton client caching across warm invocations or connection pooling (`pgbouncer` / Prisma Accelerate / Hyperdrive).
- **Bun / Deno Compatibility Drift:**
  - Check `deno.json` / `package.json` `exports` conditions and `node:` specifier prefixes.

---

## 3. Python (FastAPI / Django / Flask / Streamlit / `uv`)

- **Reading Python Tracebacks:**
  - Python tracebacks are **top-down to the failure**—read the **bottom-most frame** first for the actual exception type and message, then walk upward to the first application-owned file.
- **FastAPI / Pydantic `422 Unprocessable Entity`:**
  - Compare incoming JSON keys, types, and optional/default fields against the Pydantic `BaseModel` schema and route signature (`Body`, `Query`, `Path`).
- **Environment / Interpreter Drift:**
  - Verify which Python binary ran (`which python`, `uv run`, `.venv/bin/python` vs global Python). `ModuleNotFoundError` often means packages were installed into a different virtual environment.
- **Async Event-Loop & Blocking Calls:**
  - Synchronous blocking I/O (`requests.get`, `time.sleep`) inside `async def` endpoints stalls the event loop; check async driver usage (`httpx`, `asyncpg`).

---

## 4. AI / LLM / RAG / Agent Apps

- **Streaming SSE Truncation / Malformed JSON Chunks:**
  - Partial Server-Sent Events (`data: {...`) split across TCP buffers cause `JSON.parse` failures. Verify line-buffered SSE parsing (`\n\n` delimiter handling) and `[DONE]` sentinel checks.
- **Structured Output Parse Failures:**
  - LLMs sometimes wrap JSON in markdown fences (` ```json `) or omit optional fields; check parser/schema validation (`zod`, `pydantic`) at the model boundary.
- **RAG Embedding / Vector Store Mismatch:**
  - Dimension mismatch errors (`expected 1536, got 768`) happen when indexing and querying use different embedding models. Check model names and vector column dimensions.
- **Proxy Timeout & Rate Limits (`429` / `504`):**
  - Long streaming completions hit 10s–60s serverless gateway timeouts unless streaming responses are returned immediately.

---

## 5. BaaS & Databases (Supabase / Firebase / Prisma / Drizzle / Postgres)

- **Supabase Silent Empty Array `[]` or `42501` Permission Denied:**
  - Row-Level Security (RLS) enabled without matching `SELECT`/`INSERT`/`UPDATE` policies returns `[]` (no error) or `42501`. Check `auth.uid()` matching column types (`uuid` vs `text`) and `anon` vs `service_role` keys.
- **Common Postgres Error Codes:**
  - `23505`: Unique constraint violation (duplicate key / race condition on insert).
  - `23503`: Foreign key violation (parent record missing or deleted).
  - `22P02`: Invalid text representation (e.g., passing `"undefined"` or malformed string into a `uuid` or `integer` column).
- **Schema / Migration Drift (Prisma / Drizzle):**
  - Check if schema files (`schema.prisma`, `schema.ts`) were edited without running `migrate` / `push` / `generate`.

---

## 6. Mobile & Desktop (Flutter / React Native / Swift / Kotlin / Tauri / Electron)

- **Flutter / Dart:**
  - Separate Dart runtime/widget errors (`RenderFlex overflowed`, `Null check operator used on a null value`) from native Gradle/CocoaPods build errors.
- **React Native / Expo:**
  - Distinguish Metro bundler / JS errors from native module linking issues (requiring a dev-client rebuild rather than JS reload).
- **Swift / iOS:**
  - Watch for UI updates off `@MainActor`, missing `Info.plist` privacy usage keys, and retain cycles in closures (`[weak self]`).
- **Tauri / Electron:**
  - Check IPC command allowlists/capabilities (`capabilities/*.json` in Tauri v2, `contextBridge` in Electron) when frontend invokes native commands silently failing.

---

## 7. Go / Rust / PHP (Laravel)

- **Go:** Trace `nil pointer dereference` panics to unchecked error returns (`if err != nil`) or uninitialized struct/map fields; inspect the first application frame in the goroutine dump.
- **Rust:** Trace `unwrap()` / `expect()` panics to `None`/`Err` propagation; for borrow/lifetime/trait compiler errors, fix the **first** error reported before reading cascades.
- **PHP / Laravel:** Check `storage/logs/laravel.log`, `.env` `APP_KEY`/config cache (`php artisan config:clear`), and Eloquent `$fillable` mass-assignment guards.

---

## 8. JVM (Java / Kotlin / Spring Boot) & C# / .NET

- **Java / Kotlin / Spring Boot:**
  - Follow the deepest `Caused by:` block in the stack trace. Check circular bean dependencies, missing `@Transactional` boundaries, Jackson/Kotlin serialization nullability, and Gradle/Maven transitive version conflicts.
- **C# / .NET (ASP.NET Core / EF Core):**
  - Look at the innermost `InnerException`. Check DI service lifetime mismatches (injecting `Scoped` DbContext into a `Singleton` service) and unapplied EF Core migrations.

---

## 9. Ruby (Rails) & Elixir (Phoenix)

- **Ruby / Rails:** Inspect `ActiveRecord::RecordInvalid` / silent `save` returning `false` (use `save!` or inspect `.errors.full_messages`), Zeitwerk constant autoload naming mismatches, and `params.permit(...)` strong-parameter stripping.
- **Elixir / Phoenix:** Read GenServer crash reasons (`{:badmatch, ...}`, `:noproc`), check supervisor restart cascades, and inspect `Ecto.Changeset` validation errors (`changeset.errors`).

---

## 10. C / C++ / Zig & Game Engines (Unity / Godot / Roblox)

- **C / C++ / Zig:**
  - Compile/run with AddressSanitizer/UBSan (`-fsanitize=address,undefined`) when tracing `SIGSEGV` or memory corruption; fix the first compiler/linker (`undefined reference`) diagnostic first.
- **Unity (C#) / Godot (GDScript) / Roblox (Luau):**
  - Verify scene-tree node paths (`GetNode`), lifecycle ordering (`Awake`/`_ready` vs `Start`/`_process` vs `_physics_process`), and null Inspector/Export bindings.

---

## 11. Cloud, Containers & CI (Vercel / Cloudflare / Docker / GitHub Actions)

- **Works locally, fails on deploy/CI:**
  - Check case-sensitive file imports (`./Card` vs `./card` fails on Linux).
  - Check missing build-time vs runtime environment variables in Vercel/Cloudflare/GitHub Secrets.
  - Check container port binding (`127.0.0.1` vs `0.0.0.0`) in Docker/Compose.

---

## 12. Universal / Unlisted Language Fallback

When debugging a language or framework not listed above (e.g., Haskell, Scala, Lua, Perl, R, Solidity, embedded C, shell scripts):
1. Isolate the **first application-owned frame** (filename, line number, symbol) from the compiler, interpreter, or runtime log.
2. Check dependency manifests, runtime/toolchain versions, environment variables, and recent `git diff` (or recent mtime files in Non-Git directories).
3. Run the minimal native unit/check command directly and verify the root-cause patch without silencing errors or weakening assertions.

---

## 12. Universal / Unlisted Language Fallback

When debugging any language or tool not listed above:
1. Read the root manifest/build file (`Makefile`, `justfile`, `Package.swift`, `CMakeLists.txt`, etc.) to find exact build, test, and run commands.
2. Locate the entry point and error output stream (compiler error, runtime panic, or test runner failure).
3. Fix the **first** failing diagnostic or trace backward from the failing line to the data/state origin using exact `file:line` evidence.
