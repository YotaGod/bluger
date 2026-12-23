# bluger optional helper scripts

Zero-dependency helpers installed alongside the skill under `<installed-skill>/scripts/`. Use **Node.js `>=18`** or **Python 3** when available; otherwise follow the Zero-CLI steps in [`SKILL.md`](../SKILL.md).

| Script | Purpose | Usage |
|---|---|---|
| `redact.mjs` | Redacts JWTs, Bearer/Basic/Token schemes, headers (`Authorization`, `Cookie`, `Set-Cookie`, `x-api-key`, `x-csrf-token`), raw/escaped JSON secrets, PEM private keys, query strings, AI/Cloud keys (`sk-proj-`, `sk-ant-`, `AIza`, `AKIA`, `xox*`, `whsec_`, `gh*`), and DB URI passwords (`@`-safe). | `node "<installed-skill>/scripts/redact.mjs" <file> --in-place` |
| `next-report-path.mjs` | Computes the next numbered `blu-result/bluger/reports/debug (N + 1).md` path. | `node "<installed-skill>/scripts/next-report-path.mjs" .` |
| `validate-report.mjs` | Validates the 5 required headings, real `file:line` citations (ignoring timestamps and URL ports), verification status consistency, and absence of unredacted secrets. | `node "<installed-skill>/scripts/validate-report.mjs" <report-path>` |
| `build-report.mjs` | Single-command report generator for any language: computes `N + 1`, redacts secrets, renders `debug (N + 1).md`, and validates it. | `node "<installed-skill>/scripts/build-report.mjs" --config debug-run.json --project-root .` |
| `mcp_server.mjs` | Pure-stdlib Node.js stdio MCP server (`bluger_next_report_path`, `bluger_redact`, `bluger_validate_report`, `bluger_collect_context`). | `node "<installed-skill>/scripts/mcp_server.mjs" .` |
| `bluger_cli.py` | Pure-stdlib Python 3 parity CLI + `mcp` server for non-Node environments. | `python "<installed-skill>/scripts/bluger_cli.py" --help` |
