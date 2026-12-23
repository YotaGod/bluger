#!/usr/bin/env node
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

import { redactText } from "../skills/bluger/scripts/redact.mjs";
import { getNextReportPath } from "../skills/bluger/scripts/next-report-path.mjs";
import { validateReportContent } from "../skills/bluger/scripts/validate-report.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, "..");

function parseQuotedList(block) {
  return [...block.matchAll(/"([^"]+)"/g)].map((m) => m[1]);
}

// 1. Validate SKILL.md frontmatter
const skillMd = fs.readFileSync(path.join(ROOT, "skills", "bluger", "SKILL.md"), "utf8");
assert.match(skillMd, /^---\r?\n[\s\S]*?name:\s*bluger\r?\n/m, "SKILL.md must declare name: bluger");
assert.match(skillMd, /license:\s*MIT/m, "SKILL.md must declare license: MIT");
assert.match(skillMd, /version:\s*"1\.1\.0"/m, "SKILL.md must declare version 1.1.0");
assert.match(skillMd, /author:\s*"bluger"/m, "SKILL.md must declare author: bluger");

// 2. Validate installer FILES parity (root and scripts/ copies) and file existence
const installSh = fs.readFileSync(path.join(ROOT, "scripts", "install.sh"), "utf8");
const installPs1 = fs.readFileSync(path.join(ROOT, "scripts", "install.ps1"), "utf8");
const rootInstallSh = fs.readFileSync(path.join(ROOT, "install.sh"), "utf8");
const rootInstallPs1 = fs.readFileSync(path.join(ROOT, "install.ps1"), "utf8");

assert.equal(rootInstallSh, installSh, "Root install.sh and scripts/install.sh must match");
assert.equal(rootInstallPs1, installPs1, "Root install.ps1 and scripts/install.ps1 must match");

const shMatch = installSh.match(/FILES=\(([\s\S]*?)\)/);
const ps1Match = installPs1.match(/\$Files\s*=\s*@\(([\s\S]*?)\)/);
assert.ok(shMatch, "install.sh FILES array not found");
assert.ok(ps1Match, "install.ps1 $Files array not found");

const shFiles = parseQuotedList(shMatch[1]);
const ps1Files = parseQuotedList(ps1Match[1]);
assert.deepEqual(shFiles, ps1Files, "install.sh and install.ps1 file lists must match");

for (const rel of shFiles) {
  const full = path.join(ROOT, "skills", "bluger", rel);
  assert.ok(fs.existsSync(full), `Missing skill file: ${rel}`);
  assert.ok(fs.statSync(full).size > 0, `Empty skill file: ${rel}`);
}

// 3. Validate redact.mjs (classic + AI/Cloud/PEM/URL tokens)
const dirty = [
  "Authorization: Bearer super_secret_token_123",
  "token=my_secret_value",
  "postgres://admin:pa55word@db.internal:5432/app",
  "jwt=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U",
  "OPENAI=sk-proj-abc12345678901234567890xyz",
  "ANTHROPIC=sk-ant-api03-abc12345678901234567890xyz",
  "GOOGLE=AIzaSyDaGmWKa4JsXZ-HjGw7ISLn_3namE",
  "AWS=AKIAIOSFODNN7EXAMPLE",
  "SLACK=xoxb-1234567890-1234567890123-abcdefgh",
  "URL=https://api.example.com/hook?api_key=secret999&page=1",
  "-----BEGIN RSA PRIVATE KEY-----\nMIIEpAIBAAKCAQEAtest\n-----END RSA PRIVATE KEY-----",
].join("\n");
const cleaned = redactText(dirty);
assert.ok(!cleaned.includes("super_secret_token_123"), "Bearer token should be redacted");
assert.ok(!cleaned.includes("my_secret_value"), "token= value should be redacted");
assert.ok(!cleaned.includes("pa55word"), "DB password should be redacted");
assert.ok(cleaned.includes("[REDACTED_JWT]"), "JWT should be redacted");
assert.ok(cleaned.includes("[REDACTED_OPENAI_KEY]"), "OpenAI key should be redacted");
assert.ok(cleaned.includes("[REDACTED_ANTHROPIC_KEY]"), "Anthropic key should be redacted");
assert.ok(cleaned.includes("[REDACTED_GOOGLE_KEY]"), "Google API key should be redacted");
assert.ok(cleaned.includes("[REDACTED_AWS_KEY]"), "AWS key should be redacted");
assert.ok(cleaned.includes("[REDACTED_SLACK_TOKEN]"), "Slack token should be redacted");
assert.ok(!cleaned.includes("secret999"), "URL query secret should be redacted");
assert.ok(cleaned.includes("[REDACTED_PRIVATE_KEY]"), "PEM private key should be redacted");

// 4. Validate next-report-path.mjs
const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), "bluger-test-"));
try {
  const first = getNextReportPath(tmpRoot);
  assert.ok(first.endsWith(path.join("blu-result", "bluger", "reports", "debug (1).md")));
  fs.writeFileSync(first, "placeholder", "utf8");
  const second = getNextReportPath(tmpRoot);
  assert.ok(second.endsWith(path.join("blu-result", "bluger", "reports", "debug (2).md")));
} finally {
  fs.rmSync(tmpRoot, { recursive: true, force: true });
}

// 5. Validate validate-report.mjs (including anti-false-positive on timestamps/URLs)
const validReport = `
# Debug Report #1 — Sample
## 1. Symptom / Error
Error at src/pricing.mjs:13
## 2. Code Evidence & Investigation
- \`src/pricing.mjs:13\` — accesses \`coupon.percent\` without null check
## 3. Root Cause
Null dereference
## 4. Changes Made
- \`src/pricing.mjs:13\`
## 5. Verification Results
- PASS
`;
assert.deepEqual(validateReportContent(validReport), []);
assert.ok(validateReportContent("## 1. Symptom / Error\nonly one section").length > 0);
assert.ok(validateReportContent(`${validReport}\npostgres://u:secret@host:5432/db`).length > 0);
assert.ok(validateReportContent(`${validReport}\nkey=sk-ant-api03-abc12345678901234567890xyz`).length > 0);

const fakeLineReport = `
# Debug Report #2 — No real code line
## 1. Symptom / Error
Failed at 10:30 against http://localhost:3000
## 2. Code Evidence & Investigation
Checked server around 10:35
## 3. Root Cause
Unknown
## 4. Changes Made
None
## 5. Verification Results
FAIL
`;
const fakeLineErrors = validateReportContent(fakeLineReport);
assert.ok(fakeLineErrors.some((e) => e.includes("file:line")), "Timestamps and URLs must not satisfy file:line check");

// 6. Validate Node.js MCP server (stdio JSON-RPC)
const mcpRequests = [
  JSON.stringify({ jsonrpc: "2.0", id: 1, method: "initialize", params: {} }),
  JSON.stringify({ jsonrpc: "2.0", id: 2, method: "tools/list", params: {} }),
  JSON.stringify({ jsonrpc: "2.0", id: 3, method: "tools/call", params: { name: "bluger_redact", arguments: { text: "token=abc123" } } }),
].join("\n") + "\n";

const mcpRun = spawnSync(
  process.execPath,
  [path.join(ROOT, "skills", "bluger", "scripts", "mcp_server.mjs"), ROOT],
  { input: mcpRequests, encoding: "utf8" }
);
assert.equal(mcpRun.status, 0, `MCP server exited non-zero: ${mcpRun.stderr}`);
const mcpLines = mcpRun.stdout.trim().split(/\r?\n/).map((ln) => JSON.parse(ln));
assert.equal(mcpLines.length, 3);
assert.equal(mcpLines[0].result.serverInfo.name, "bluger-mcp");
assert.equal(mcpLines[1].result.tools.length, 4);
assert.equal(mcpLines[2].result.content[0].text, "token=[REDACTED]");

// 7. Validate regression-sample fixture reproduces failure cleanly
const fixtureTest = spawnSync(
  process.execPath,
  ["--test", path.join(ROOT, "tests", "fixtures", "regression-sample", "tests", "pricing.test.mjs")],
  { encoding: "utf8" }
);
assert.notEqual(fixtureTest.status, 0, "regression-sample fixture should fail before fix");
assert.match(fixtureTest.stdout + fixtureTest.stderr, /Cannot read properties of null/);

// 8. Validate non-git-python-sample fixture & bluger_cli.py Python parity helper
const pyFixtureDir = path.join(ROOT, "tests", "fixtures", "non-git-python-sample");
assert.ok(fs.existsSync(path.join(pyFixtureDir, "app.py")), "non-git-python-sample/app.py must exist");
assert.ok(fs.existsSync(path.join(pyFixtureDir, "test_app.py")), "non-git-python-sample/test_app.py must exist");
assert.ok(!fs.existsSync(path.join(pyFixtureDir, ".git")), "non-git-python-sample must not have .git");

for (const pyBin of ["python3", "python"]) {
  const pyCheck = spawnSync(pyBin, ["--version"], { encoding: "utf8" });
  if (pyCheck.status === 0) {
    const pyRun = spawnSync(pyBin, ["-m", "unittest", "discover", "-s", pyFixtureDir], {
      cwd: pyFixtureDir,
      encoding: "utf8",
    });
    assert.notEqual(pyRun.status, 0, "non-git-python-sample should fail before fix");
    assert.match(pyRun.stdout + pyRun.stderr, /IndexError/);

    const pyRedact = spawnSync(
      pyBin,
      [path.join(ROOT, "skills", "bluger", "scripts", "bluger_cli.py"), "redact"],
      { input: "OPENAI=sk-proj-abc12345678901234567890xyz", encoding: "utf8" }
    );
    assert.equal(pyRedact.status, 0, pyRedact.stderr);
    assert.match(pyRedact.stdout, /\[REDACTED_OPENAI_KEY\]/);
    break;
  }
}

console.log("All bluger validation checks passed.");
