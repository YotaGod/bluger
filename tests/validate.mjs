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
  const full = path.join(ROOT, "skills", "bluger", rel);
  assert.ok(fs.existsSync(full), `Missing skill file: ${rel}`);
  assert.ok(fs.statSync(full).size > 0, `Empty skill file: ${rel}`);
}

// 3. Validate redact.mjs
const dirty = [
  "Authorization: Bearer super_secret_token_123",
  "token=my_secret_value",
  "postgres://admin:pa55word@db.internal:5432/app",
  "jwt=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U",
  "openai=sk-proj-abcdefghijklmnopqrstuvwxyz123456",
  "google=AIzaSyDaGmWKa4JsXZ-HjGw7ISLn_3namBGt",
  "supabase=sbp_1234567890abcdefghijklmnop",
].join("\n");
const cleaned = redactText(dirty);
assert.ok(!cleaned.includes("super_secret_token_123"), "Bearer token should be redacted");
assert.ok(!cleaned.includes("my_secret_value"), "token= value should be redacted");
assert.ok(!cleaned.includes("pa55word"), "DB password should be redacted");
assert.ok(cleaned.includes("[REDACTED_JWT]"), "JWT should be redacted");
assert.ok(cleaned.includes("[REDACTED_OPENAI_KEY]"), "AI key should be redacted");
assert.ok(cleaned.includes("[REDACTED_GOOGLE_KEY]"), "Google key should be redacted");
assert.ok(cleaned.includes("[REDACTED_SUPABASE_KEY]"), "Supabase key should be redacted");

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

// 5. Validate validate-report.mjs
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

// 6. Validate regression-sample fixture reproduces failure cleanly
const fixtureTest = spawnSync(
  process.execPath,
  ["--test", path.join(ROOT, "tests", "fixtures", "regression-sample", "tests", "pricing.test.mjs")],
  { encoding: "utf8" }
);
assert.notEqual(fixtureTest.status, 0, "regression-sample fixture should fail before fix");
assert.match(fixtureTest.stdout + fixtureTest.stderr, /Cannot read properties of null/);

// 7. Validate non-git-python-sample fixture exists and has no .git directory
const pyFixtureDir = path.join(ROOT, "tests", "fixtures", "non-git-python-sample");
assert.ok(fs.existsSync(path.join(pyFixtureDir, "app.py")), "non-git-python-sample/app.py must exist");
assert.ok(fs.existsSync(path.join(pyFixtureDir, "test_app.py")), "non-git-python-sample/test_app.py must exist");
assert.ok(!fs.existsSync(path.join(pyFixtureDir, ".git")), "non-git-python-sample must not have .git");

// Run Python fixture & Python helper if python3/python is available
for (const pyBin of ["python3", "python"]) {
  const pyCheck = spawnSync(pyBin, ["--version"], { encoding: "utf8" });
  if (pyCheck.status === 0) {
    const pyRun = spawnSync(pyBin, ["-m", "unittest", "discover", "-s", pyFixtureDir], {
      cwd: pyFixtureDir,
      encoding: "utf8",
    });
    assert.notEqual(pyRun.status, 0, "non-git-python-sample should fail before fix");
    assert.match(pyRun.stdout + pyRun.stderr, /IndexError/);

    const pyHelper = path.join(ROOT, "skills", "bluger", "scripts", "bluger_cli.py");
    const tmpPyRoot = fs.mkdtempSync(path.join(os.tmpdir(), "bluger-py-"));
    try {
      const nextRes = spawnSync(pyBin, [pyHelper, "next-report-path", tmpPyRoot], { encoding: "utf8" });
      assert.equal(nextRes.status, 0, "bluger_cli.py next-report-path should succeed");
      assert.match(nextRes.stdout, /debug \(1\)\.md/);

      const reportFile = path.join(tmpPyRoot, "sample.md");
      fs.writeFileSync(reportFile, validReport, "utf8");
      const valRes = spawnSync(pyBin, [pyHelper, "validate-report", reportFile], { encoding: "utf8" });
      assert.equal(valRes.status, 0, "bluger_cli.py validate-report should pass for valid report");
    } finally {
      fs.rmSync(tmpPyRoot, { recursive: true, force: true });
    }
    break;
  }
}

// 8. End-to-end installer lifecycle test (--target -> install -> --upgrade -> --uninstall)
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

    const shUpgrade = spawnSync("bash", [path.join(ROOT, "scripts", "install.sh"), "--target", tmpInstallTarget, "--upgrade"], { encoding: "utf8" });
    assert.equal(shUpgrade.status, 0, `install.sh --upgrade failed: ${shUpgrade.stderr}`);

    const shUninstall = spawnSync("bash", [path.join(ROOT, "scripts", "install.sh"), "--target", tmpInstallTarget, "--uninstall"], { encoding: "utf8" });
    assert.equal(shUninstall.status, 0, `install.sh --uninstall failed: ${shUninstall.stderr}`);
    assert.ok(!fs.existsSync(tmpInstallTarget), "Target directory should be removed after --uninstall");
  }
} finally {
  fs.rmSync(tmpInstallTarget, { recursive: true, force: true });
}

// 8. Validate universal multi-language playbooks & blupaw artifact path consistency
const playbooks = fs.readFileSync(path.join(ROOT, "skills", "bluger", "references", "stack-playbooks.md"), "utf8");
for (const expected of ["Firebase", "Tauri", "Electron", "Rails", "ASP.NET Core", "Universal / Unlisted Language Fallback"]) {
  assert.ok(playbooks.includes(expected), `stack-playbooks.md must include ${expected}`);
}
assert.ok(skillMd.includes("blu-result/blupaw/artifacts/"), "SKILL.md must check blu-result/blupaw/artifacts/");
assert.ok(skillMd.includes("<skill-dir>/scripts/"), "SKILL.md must qualify helper scripts with <skill-dir>/scripts/");

console.log("All bluger validation checks passed.");
