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
import { buildDebugReport } from "../skills/bluger/scripts/build-report.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, "..");

function parseQuotedList(block) {
  return [...block.matchAll(/"([^"]+)"/g)].map((m) => m[1]);
}

// 1. Validate SKILL.md frontmatter, relative links, and version sync
const skillDir = path.join(ROOT, "skills", "bluger");
const skillMd = fs.readFileSync(path.join(skillDir, "SKILL.md"), "utf8");
assert.match(skillMd, /^---\r?\n[\s\S]*?name:\s*bluger\r?\n/m, "SKILL.md must declare name: bluger");
assert.match(skillMd, /license:\s*MIT/m, "SKILL.md must declare license: MIT");
const verMatch = skillMd.match(/version:\s*"([^"]+)"/);
assert.ok(verMatch, "SKILL.md must declare string metadata.version");
const version = verMatch[1];
assert.equal(version, "1.1.0", "Expected SKILL.md version 1.1.0");
assert.match(skillMd, /author:\s*"bluger"/m, "SKILL.md must declare author: bluger");

assert.ok(fs.readFileSync(path.join(ROOT, "README.md"), "utf8").includes(`v${version}`), "README.md version mismatch");
assert.ok(fs.readFileSync(path.join(ROOT, "CHANGELOG.md"), "utf8").includes(`## [${version}]`), "CHANGELOG.md version mismatch");
assert.ok(fs.readFileSync(path.join(ROOT, "docs", "copy-paste-prompt.md"), "utf8").includes(`v${version}`), "copy-paste-prompt.md version mismatch");
assert.ok(fs.readFileSync(path.join(ROOT, "tests", "scenarios", "root-cause-trace.md"), "utf8").includes(`v${version}`), "scenario version mismatch");

for (const linkMatch of skillMd.matchAll(/\[[^\]]+\]\(([^)]+)\)/g)) {
  const target = linkMatch[1];
  if (target.startsWith("http://") || target.startsWith("https://") || target.startsWith("#")) continue;
  const resolved = path.resolve(skillDir, target);
  assert.ok(fs.existsSync(resolved) && fs.statSync(resolved).size > 0, `Broken or empty SKILL.md link: ${target}`);
}

// 2. Validate installer FILES parity and file existence
const installSh = fs.readFileSync(path.join(ROOT, "scripts", "install.sh"), "utf8");
const installPs1 = fs.readFileSync(path.join(ROOT, "scripts", "install.ps1"), "utf8");

const shMatch = installSh.match(/FILES=\(([\s\S]*?)\)/);
const ps1Match = installPs1.match(/\$Files\s*=\s*@\(([\s\S]*?)\)/);
assert.ok(shMatch, "install.sh FILES array not found");
assert.ok(ps1Match, "install.ps1 $Files array not found");

const shFiles = parseQuotedList(shMatch[1]);
const ps1Files = parseQuotedList(ps1Match[1]);
assert.deepEqual(shFiles, ps1Files, "install.sh and install.ps1 file lists must match");

for (const rel of shFiles) {
  const full = path.join(skillDir, rel);
  assert.ok(fs.existsSync(full), `Missing skill file: ${rel}`);
  assert.ok(fs.statSync(full).size > 0, `Empty skill file: ${rel}`);
}

// 3. Validate redact.mjs across auth, JSON, PEM, AI, cloud, and DB secrets
const dirty = [
  "Authorization: Bearer super_secret_token_123",
  "token=my_secret_value",
  "postgres://admin:pa55word@db.internal:5432/app",
  "jwt=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U",
  "openai=sk-proj-abcdefghijklmnopqrstuvwxyz123456",
  "google=AIzaSyDaGmWKa4JsXZ-HjGw7ISLn_3namBGt",
  "supabase=sbp_1234567890abcdefghijklmnop",
  "aws=AKIAIOSFODNN7EXAMPLE",
  "-----BEGIN PRIVATE KEY-----\nABCSECRET123\n-----END PRIVATE KEY-----",
].join("\n");
const cleaned = redactText(dirty);
for (const secret of ["super_secret_token_123", "my_secret_value", "pa55word", "AIzaSyDaGmWKa4JsXZ", "AKIAIOSFODNN7EXAMPLE", "ABCSECRET123"]) {
  assert.ok(!cleaned.includes(secret), `Secret leaked after redaction: ${secret}`);
}
assert.ok(cleaned.includes("[REDACTED_JWT]"), "JWT should be redacted");
assert.ok(cleaned.includes("[REDACTED_OPENAI_KEY]"), "AI key should be redacted");
assert.ok(cleaned.includes("[REDACTED_GOOGLE_KEY]"), "Google key should be redacted");
assert.ok(cleaned.includes("[REDACTED_SUPABASE_KEY]"), "Supabase key should be redacted");
assert.ok(cleaned.includes("[REDACTED_AWS_KEY]"), "AWS key should be redacted");
assert.ok(cleaned.includes("[REDACTED_PRIVATE_KEY]"), "PEM private key should be redacted");

// 4. Validate next-report-path.mjs and build-report.mjs
const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), "bluger-test-"));
try {
  const first = getNextReportPath(tmpRoot);
  assert.ok(first.endsWith(path.join("blu-result", "bluger", "reports", "debug (1).md")));
  const built = buildDebugReport({
    title: "Coupon null check",
    project: "regression-sample",
    module: "src/pricing.mjs",
    status: "Resolved & Verified",
    errorMessage: "Authorization: Bearer leak_in_error_log_123",
    reproCommand: "node --test tests/pricing.test.mjs",
    evidence: ["`src/pricing.mjs:13` — reads `coupon.percent` without null guard"],
    symptom: "TypeError on null coupon",
    rootCause: "Missing null guard at src/pricing.mjs:13",
    changes: ["`src/pricing.mjs:13`: Added optional null check"],
    verifyCommand: "node --test tests/pricing.test.mjs",
    verifyResult: "PASS (2/2)",
    verifyOutput: "ok 2",
  }, { projectRoot: tmpRoot });
  assert.ok(fs.existsSync(built.reportPath));
  assert.ok(!built.content.includes("leak_in_error_log_123"));
  const second = getNextReportPath(tmpRoot);
  assert.ok(second.endsWith(path.join("blu-result", "bluger", "reports", "debug (2).md")));
} finally {
  fs.rmSync(tmpRoot, { recursive: true, force: true });
}

// 5. Validate validate-report.mjs positive and negative checks
const validReport = `
# Debug Report #1 — Sample
- **Status:** Resolved & Verified
## 1. Symptom / Error
Error at src/pricing.mjs:13
## 2. Code Evidence & Investigation
- \`src/pricing.mjs:13\` — accesses \`coupon.percent\` without null check
## 3. Root Cause
Null dereference
## 4. Changes Made
- \`src/pricing.mjs:13\`
## 5. Verification Results
- **Re-run of Failing Scenario:**
  - Command: \`node --test\`
  - Result: PASS
`;
assert.deepEqual(validateReportContent(validReport), []);
assert.ok(validateReportContent("## 1. Symptom / Error\nonly one section").length > 0);
assert.ok(validateReportContent(`${validReport}\npostgres://u:secret@host:5432/db`).length > 0);
assert.ok(validateReportContent(`${validReport}\nkey=AIzaSyDaGmWKa4JsXZ-HjGw7ISLn_3namBGt`).length > 0);
assert.ok(
  validateReportContent(`
- **Date:** 2026-12-23 11:00
- **Base URL:** http://localhost:3000
## 1. Symptom / Error
Failed at http://127.0.0.1:3000
## 2. Code Evidence & Investigation
- Traced manually
## 3. Root Cause
Bug
## 4. Changes Made
- Updated config
## 5. Verification Results
- Result: PASS
`).length > 0,
  "validateReportContent must reject timestamp/URL port matches lacking source file:line citations"
);
assert.ok(
  validateReportContent(validReport.replace("  - Result: PASS", "  - Result: NOT RUN")).length > 0,
  "validateReportContent must reject Resolved & Verified when verification result is NOT RUN"
);

// 6. Validate regression-sample fixture reproduces failure cleanly
const fixtureTest = spawnSync(
  process.execPath,
  ["--test", path.join(ROOT, "tests", "fixtures", "regression-sample", "tests", "pricing.test.mjs")],
  { encoding: "utf8" }
);
assert.notEqual(fixtureTest.status, 0, "regression-sample fixture should fail before fix");
assert.match(fixtureTest.stdout + fixtureTest.stderr, /Cannot read properties of null/);

// 7. Validate non-git-python-sample fixture & bluger_cli.py
const pyFixtureDir = path.join(ROOT, "tests", "fixtures", "non-git-python-sample");
assert.ok(fs.existsSync(path.join(pyFixtureDir, "app.py")), "non-git-python-sample/app.py must exist");
assert.ok(fs.existsSync(path.join(pyFixtureDir, "test_app.py")), "non-git-python-sample/test_app.py must exist");
assert.ok(!fs.existsSync(path.join(pyFixtureDir, ".git")), "non-git-python-sample must not have .git");

const pyEnv = { ...process.env, PYTHONDONTWRITEBYTECODE: "1" };
for (const pyBin of ["python3", "python"]) {
  const pyCheck = spawnSync(pyBin, ["--version"], { encoding: "utf8" });
  if (pyCheck.status === 0) {
    const pyRun = spawnSync(pyBin, ["-B", "-m", "unittest", "discover", "-s", pyFixtureDir], {
      cwd: pyFixtureDir,
      env: pyEnv,
      encoding: "utf8",
    });
    assert.notEqual(pyRun.status, 0, "non-git-python-sample should fail before fix");
    assert.match(pyRun.stdout + pyRun.stderr, /IndexError/);

    const pyCli = path.join(skillDir, "scripts", "bluger_cli.py");
    const tmpPyRoot = fs.mkdtempSync(path.join(os.tmpdir(), "bluger-py-"));
    try {
      const nextRes = spawnSync(pyBin, ["-B", pyCli, "next-report-path", tmpPyRoot], { env: pyEnv, encoding: "utf8" });
      assert.equal(nextRes.status, 0, `bluger_cli.py next-report-path failed: ${nextRes.stderr}`);
      assert.match(nextRes.stdout, /debug \(1\)\.md/);

      const reportFile = path.join(tmpPyRoot, "sample.md");
      fs.writeFileSync(reportFile, validReport, "utf8");
      const valRes = spawnSync(pyBin, ["-B", pyCli, "validate-report", reportFile], { env: pyEnv, encoding: "utf8" });
      assert.equal(valRes.status, 0, `bluger_cli.py validate-report failed: ${valRes.stderr}`);

      const ctxRes = spawnSync(pyBin, ["-B", pyCli, "context", "--path", pyFixtureDir], { env: pyEnv, encoding: "utf8" });
      assert.equal(ctxRes.status, 0, `bluger_cli.py context failed: ${ctxRes.stderr}`);
      const ctx = JSON.parse(ctxRes.stdout);
      assert.equal(ctx.is_git, false);
    } finally {
      fs.rmSync(tmpPyRoot, { recursive: true, force: true });
    }
    break;
  }
}

// 8. Validate Node MCP server stdio handshake
const mcpRes = spawnSync(
  process.execPath,
  [path.join(skillDir, "scripts", "mcp_server.mjs"), ROOT],
  {
    input: `${JSON.stringify({ jsonrpc: "2.0", id: 1, method: "initialize" })}\n${JSON.stringify({ jsonrpc: "2.0", id: 2, method: "tools/list" })}\n`,
    encoding: "utf8",
  }
);
assert.equal(mcpRes.status, 0, `mcp_server.mjs exited non-zero: ${mcpRes.stderr}`);
assert.match(mcpRes.stdout, /bluger-mcp/);
assert.match(mcpRes.stdout, /bluger_validate_report/);

// 9. End-to-end installer lifecycle test (--target -> install -> --upgrade -> --uninstall)
const tmpInstallTarget = path.join(os.tmpdir(), `bluger-inst-${Date.now()}`);
try {
  if (process.platform === "win32") {
    const psInstall = spawnSync(
      "powershell",
      ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", path.join(ROOT, "scripts", "install.ps1"), "-Target", tmpInstallTarget],
      { encoding: "utf8" }
    );
    assert.equal(psInstall.status, 0, `install.ps1 -Target failed: ${psInstall.stderr}`);
    assert.ok(fs.existsSync(path.join(tmpInstallTarget, "SKILL.md")));
    assert.ok(fs.existsSync(path.join(tmpInstallTarget, "scripts", "bluger_cli.py")));
    assert.ok(fs.existsSync(path.join(tmpInstallTarget, "scripts", "build-report.mjs")));

    const psUpgrade = spawnSync(
      "powershell",
      ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", path.join(ROOT, "scripts", "install.ps1"), "-Target", tmpInstallTarget, "-Upgrade"],
      { encoding: "utf8" }
    );
    assert.equal(psUpgrade.status, 0, `install.ps1 -Upgrade failed: ${psUpgrade.stderr}`);

    const psUninstall = spawnSync(
      "powershell",
      ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", path.join(ROOT, "scripts", "install.ps1"), "-Target", tmpInstallTarget, "-Uninstall"],
      { encoding: "utf8" }
    );
    assert.equal(psUninstall.status, 0, `install.ps1 -Uninstall failed: ${psUninstall.stderr}`);
    assert.ok(!fs.existsSync(tmpInstallTarget), "Target directory should be removed after -Uninstall");
  } else {
    const shInstall = spawnSync("bash", [path.join(ROOT, "scripts", "install.sh"), "--target", tmpInstallTarget], { encoding: "utf8" });
    assert.equal(shInstall.status, 0, `install.sh --target failed: ${shInstall.stderr}`);
    assert.ok(fs.existsSync(path.join(tmpInstallTarget, "SKILL.md")));
    assert.ok(fs.existsSync(path.join(tmpInstallTarget, "scripts", "bluger_cli.py")));
    assert.ok(fs.existsSync(path.join(tmpInstallTarget, "scripts", "build-report.mjs")));

    const shUpgrade = spawnSync("bash", [path.join(ROOT, "scripts", "install.sh"), "--target", tmpInstallTarget, "--upgrade"], { encoding: "utf8" });
    assert.equal(shUpgrade.status, 0, `install.sh --upgrade failed: ${shUpgrade.stderr}`);

    const shUninstall = spawnSync("bash", [path.join(ROOT, "scripts", "install.sh"), "--target", tmpInstallTarget, "--uninstall"], { encoding: "utf8" });
    assert.equal(shUninstall.status, 0, `install.sh --uninstall failed: ${shUninstall.stderr}`);
    assert.ok(!fs.existsSync(tmpInstallTarget), "Target directory should be removed after --uninstall");
  }
} finally {
  fs.rmSync(tmpInstallTarget, { recursive: true, force: true });
}

// 10. Validate universal multi-language playbooks & blupaw artifact path consistency
const playbooks = fs.readFileSync(path.join(skillDir, "references", "stack-playbooks.md"), "utf8");
for (const expected of ["Firebase", "Tauri", "Electron", "Rails", "ASP.NET Core", "Universal / Unlisted Language Fallback"]) {
  assert.ok(playbooks.includes(expected), `stack-playbooks.md must include ${expected}`);
}
assert.ok(skillMd.includes("blu-result/blupaw/artifacts/"), "SKILL.md must check blu-result/blupaw/artifacts/");
assert.ok(skillMd.includes("<skill-dir>/scripts/"), "SKILL.md must qualify helper scripts with <skill-dir>/scripts/");

console.log("All bluger validation checks passed.");
