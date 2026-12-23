#!/usr/bin/env node
/**
 * Computes the next numbered debug report path:
 *   blu-result/bluger/reports/debug (N + 1).md
 * Usage:
 *   node next-report-path.mjs [project-root]
 */
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

export function getNextReportPath(projectRoot = process.cwd()) {
  const reportsDir = path.join(projectRoot, "blu-result", "bluger", "reports");
  fs.mkdirSync(reportsDir, { recursive: true });

  const entries = fs.readdirSync(reportsDir, { withFileTypes: true });
  let maxN = 0;
  for (const entry of entries) {
    if (!entry.isFile()) continue;
    const match = /^debug \((\d+)\)\.md$/i.exec(entry.name);
    if (match) {
      const n = Number.parseInt(match[1], 10);
      if (n > maxN) maxN = n;
    }
  }

  return path.join(reportsDir, `debug (${maxN + 1}).md`);
}

const isMain = Boolean(process.argv[1]) && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href;

if (isMain) {
  const args = process.argv.slice(2);
  if (args.includes("--help") || args.includes("-h")) {
    console.log("Usage: node next-report-path.mjs [project-root]");
    process.exit(0);
  }
  const root = args[0] || process.cwd();
  console.log(getNextReportPath(root));
}
