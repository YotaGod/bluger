# bluger optional helper scripts

Zero-dependency **Node.js ESM** helpers (`>=18`) installed alongside the skill under `<installed-skill>/scripts/`. Use them when Node.js is available; otherwise follow the runtime-agnostic steps in `SKILL.md`.

| Script | Purpose | Usage |
|---|---|---|
| `redact.mjs` | Redacts JWTs, Bearer/Basic/Token schemes, headers (`Authorization`, `Cookie`, `x-api-key`, `x-csrf-token`), raw/escaped/single-quoted JSON secrets, PEM private keys, query strings, AI/Cloud keys, and DB URI passwords (`@`-safe). | `node "<installed-skill>/scripts/redact.mjs" <file> --in-place` |
| `next-report-path.mjs` | Computes the next numbered `blu-result/bluger/reports/debug (N + 1).md` path. | `node "<installed-skill>/scripts/next-report-path.mjs" .` |
| `validate-report.mjs` | Validates the 5 required headings, real `file:line` citations (ignoring timestamps and URL ports), verification status consistency, and absence of unredacted secrets. | `node "<installed-skill>/scripts/validate-report.mjs" <report-path>` |
| `build-report.mjs` | Single-command report generator for any language: computes `N + 1`, redacts secrets, renders `debug (N + 1).md`, and validates it. | `node "<installed-skill>/scripts/build-report.mjs" --config debug-run.json --project-root .` |
