#!/usr/bin/env node
/**
 * Validates that a bluger debug report follows the required 5-section format,
 * includes valid file:line code evidence, and contains no unredacted secrets.
 * Usage:
 *   node validate-report.mjs <path/to/debug (X).md>
 */
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const REQUIRED_SECTIONS = [
  /^##\s+1\.\s+Symptom\s*\/\s*Error/m,
  /^##\s+2\.\s+Code Evidence\s*&\s*Investigation/m,
  /^##\s+3\.\s+Root Cause/m,
  /^##\s+4\.\s+Changes Made/m,
  /^##\s+5\.\s+Verification Results/m,
];

// Matches code paths with file extension or source prefix + :line (excludes URLs like http://localhost:3000 and times like 10:30)
const FILE_LINE_REGEX = /(?:^|[\s(`"'\[])(?!https?:\/\/)(?:[A-Za-z0-9_.@\/\\-]+\.[A-Za-z0-9]{1,12}|(?:src|app|apps|lib|cmd|pkg|internal|tests?|crates|packages|services|modules|scripts|components|routes|pages)\/[A-Za-z0-9_./\\-]+):\d+\b/;

const SECRET_LEAK_PATTERNS = [
  /-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----/,
  /\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b/,
  /\bsk-ant-[A-Za-z0-9\-_]{20,}\b/,
  /\bsk-(?:proj-|svcacct-|admin-)?[A-Za-z0-9\-_]{20,}\b/,
  /\bAIza[0-9A-Za-z\-_]{30,}\b/,
  /\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/,
  /\bxox[baprs]-[0-9A-Za-z-]{10,}\b/,
  /\b(?:sk|pk|rk)_(?:live|test)_[A-Za-z0-9]{16,}\b/,
  /\bwhsec_[A-Za-z0-9]{16,}\b/,
  /\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})\b/,
  /[?&](?:api[_-]?key|secret|token|access_token|refresh_token|password|passwd)=(?!\[REDACTED\])[^&\s"'`]+/i,
  /(?:postgres|postgresql|mysql|mongodb(?:\+srv)?|redis|amqp|mssql):\/\/[^:\s/]+:(?!\[REDACTED\])[^@\s/]+@/i,
];

export function validateReportContent(content) {
  const errors = [];
  if (!content || !content.trim()) {
    return ["Report is empty."];
  }

  for (const pattern of REQUIRED_SECTIONS) {
    if (!pattern.test(content)) {
      errors.push(`Missing required section matching: ${pattern}`);
    }
  }

  if (!FILE_LINE_REGEX.test(content)) {
    errors.push("Missing file:line code evidence reference.");
  }

  const statusMatch = content.match(/^-\s*\*\*Status:\*\*\s*(.+)$/m);
  if (statusMatch && /Resolved\s*&\s*Verified/i.test(statusMatch[1])) {
    const sec5Match = content.match(/^##\s+5\.\s+Verification Results[\s\S]*$/m);
    if (sec5Match) {
      const primaryResult = sec5Match[0].match(/^-\s*\*\*Re-run of Failing Scenario:\*\*[\s\S]*?^\s*-\s*Result:\s*(.+)$/m);
      if (primaryResult && /\b(?:NOT RUN|FAIL|BLOCKED)\b/i.test(primaryResult[1])) {
        errors.push(`Status claims 'Resolved & Verified' but Verification Results reports '${primaryResult[1].trim()}'.`);
      }
    }
  }

  for (const leak of SECRET_LEAK_PATTERNS) {
    if (leak.test(content)) {
      errors.push(`Potential unredacted secret detected (${leak}). Run redact helper before saving.`);
    }
  }

  return errors;
}

const isMain = Boolean(process.argv[1]) && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href;

if (isMain) {
  const args = process.argv.slice(2);
  if (args.includes("--help") || args.includes("-h")) {
    console.log("Usage: node validate-report.mjs <report-path>");
    process.exit(0);
  }
  const filePath = args[0];
  if (!filePath) {
    console.error("Usage: node validate-report.mjs <report-path>");
    process.exit(1);
  }
  const content = fs.readFileSync(filePath, "utf8");
  const errors = validateReportContent(content);
  if (errors.length > 0) {
    for (const err of errors) {
      console.error(`ERROR: ${err}`);
    }
    process.exit(1);
  }
  console.log(`OK: ${filePath}`);
}
