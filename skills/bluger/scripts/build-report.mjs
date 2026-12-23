#!/usr/bin/env node
/**
 * Builds, redacts, writes, and validates a numbered debug report:
 *   blu-result/bluger/reports/debug (N + 1).md
 * Usage:
 *   node build-report.mjs --config debug-run.json [--project-root .]
 */
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import { redactText } from "./redact.mjs";
import { getNextReportPath } from "./next-report-path.mjs";
import { validateReportContent } from "./validate-report.mjs";

function safeFence(raw) {
  const clean = redactText(raw ?? "");
  const runs = clean.match(/`+/g) || [];
  const maxRun = runs.reduce((m, r) => Math.max(m, r.length), 0);
  const fence = "`".repeat(Math.max(3, maxRun + 1));
  return `${fence}text\n${clean}\n${fence}`;
}

function listLines(items, fallback = "- None") {
  if (!items || items.length === 0) return fallback;
  return items.map((item) => `- ${redactText(item)}`).join("\n");
}

export function buildDebugReport(data, { projectRoot = process.cwd() } = {}) {
  const outPath = getNextReportPath(projectRoot);
  const matchNum = /debug \((\d+)\)\.md$/i.exec(path.basename(outPath));
  const runNum = matchNum ? matchNum[1] : "1";
  const now = data.date || new Date().toISOString().replace("T", " ").slice(0, 16) + " UTC";

  const content = `# Debug Report #${runNum} — ${redactText(data.title || "Root-Cause Debug Report")}

- **Date:** ${now}
- **Target Project / Module:** \`${redactText(data.project || ".")}\` / \`${redactText(data.module || "unknown")}\`
- **Trigger / Source:** ${redactText(data.trigger || "Failed test / runtime error")}
- **Status:** ${data.status || "Partially Verified"}

---

## 1. Symptom / Error

- **Error / Failure Message:**
${safeFence(data.errorMessage || "Not provided")}
- **Reproduction Command / Flow:**
  \`${redactText(data.reproCommand || "Not provided")}\`
- **Related Reports / Artifacts Checked:**
${listLines(data.relatedArtifacts, "- None")}

---

## 2. Code Evidence & Investigation

- **Repository Context (\`git status\` / \`git diff\` or Non-Git recent files):**
${listLines(data.repoContext, "- Inspected workspace state")}
- **Architecture & Impact Trace (\`bluarc\`):**
  - **Map Used:** ${redactText(data.mapUsed || "Not available (traced manually)")}
  - **Data Flow:** ${redactText(data.dataFlow || "See evidence below")}
  - **Connected Modules / Blast Radius:** ${redactText(data.blastRadius || "None identified")}
- **Code Evidence (\`file:line\`):**
${listLines(data.evidence, "- See Changes Made")}

---

## 3. Root Cause

- **Symptom:** ${redactText(data.symptom || "See Section 1")}
- **Root Cause:** ${redactText(data.rootCause || "Unverified")}

---

## 4. Changes Made

${listLines(data.changes, "- None")}
- \`.gitignore\`: ${redactText(data.gitignoreStatus || "Confirmed blu-result/ is ignored")}

---

## 5. Verification Results

- **Re-run of Failing Scenario:**
  - Command: \`${redactText(data.verifyCommand || "Not run")}\`
  - Result: ${redactText(data.verifyResult || "NOT RUN")}
  - Output Summary:
${safeFence(data.verifyOutput || "No output captured")}
- **Regression / Connected Module Checks:**
  - Command: \`${redactText(data.regressionCommand || "None run")}\`
  - Result: ${redactText(data.regressionResult || "NOT RUN")}
`;

  const errors = validateReportContent(content);
  if (errors.length > 0) {
    throw new Error(`Invalid generated debug report:\n${errors.join("\n")}`);
  }

  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, content, "utf8");
  return { reportPath: outPath, content };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const args = process.argv.slice(2);
  if (args.includes("--help") || args.includes("-h")) {
    console.log("Usage: node build-report.mjs --config <debug-run.json> [--project-root <dir>]");
    process.exit(0);
  }
  const getArg = (flag) => {
    const idx = args.indexOf(flag);
    return idx >= 0 ? args[idx + 1] : null;
  };
  const cfgPath = getArg("--config");
  if (!cfgPath) {
    console.log("Usage: node build-report.mjs --config <debug-run.json> [--project-root <dir>]");
    process.exit(1);
  }
  const projectRoot = getArg("--project-root") || process.cwd();
  const rawJson = fs.readFileSync(cfgPath, "utf8").replace(/^\uFEFF/, "");
  const data = JSON.parse(rawJson);
  const { reportPath } = buildDebugReport(data, { projectRoot });
  console.log(`OK: wrote ${reportPath}`);
}
