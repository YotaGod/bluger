#!/usr/bin/env node
/**
 * Redacts common secrets, API keys, tokens, and credentials from debug logs or report text.
 * Usage:
 *   node redact.mjs <input-file> [--in-place]
 *   cat error.log | node redact.mjs
 */
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const PATTERNS = [
  [/-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----[\s\S]*?-----END [A-Z0-9 ]*PRIVATE KEY-----/g, "[REDACTED_PRIVATE_KEY]"],
  [/(\b(?:Authorization|Cookie|Set-Cookie|x-api-key|x-csrf-token):\s*(?:Bearer|Basic|Token)?\s*)[^\r\n]+/gi, "$1[REDACTED]"],
  [/(\bBearer\s+)[A-Za-z0-9\-._~+/]+=*/gi, "$1[REDACTED]"],
  [/\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b/g, "[REDACTED_JWT]"],
  [/\bsk-ant-[A-Za-z0-9\-_]{20,}\b/g, "[REDACTED_ANTHROPIC_KEY]"],
  [/\bsk-(?:proj-|svcacct-|admin-)?[A-Za-z0-9\-_]{20,}\b/g, "[REDACTED_OPENAI_KEY]"],
  [/\bAIza[0-9A-Za-z\-_]{30,}\b/g, "[REDACTED_GOOGLE_KEY]"],
  [/\b(?:sbp|sb_secret)_[0-9A-Za-z_-]{20,}\b/g, "[REDACTED_SUPABASE_KEY]"],
  [/\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/g, "[REDACTED_AWS_KEY]"],
  [/\bxox[baprs]-[0-9A-Za-z-]{10,}\b/g, "[REDACTED_SLACK_TOKEN]"],
  [/\b(?:sk|pk|rk)_(?:live|test)_[A-Za-z0-9]{16,}\b/g, "[REDACTED_KEY]"],
  [/\bwhsec_[A-Za-z0-9]{16,}\b/g, "[REDACTED_WEBHOOK_SECRET]"],
  [/\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})\b/g, "[REDACTED_GH_TOKEN]"],
  [/([?&](?:api[_-]?key|secret|token|access_token|refresh_token|password|passwd|key)=)[^&\s"'`]+/gi, "$1[REDACTED]"],
  [/(\\(?:["'])(?:api[_-]?key|secret|token|password|passwd|pwd|client_secret|access_token|refresh_token|service_role_key|anon_key|private_key)\\(?:["'])\s*:\s*\\(?:["']))[^\\\r\n]+/gi, "$1[REDACTED]"],
  [/(\b(?:api[_-]?key|secret|token|password|passwd|pwd|client_secret|access_token|refresh_token|service_role_key|anon_key|private_key|aws_secret_access_key)\s*[:=]\s*["']?)[^\s"'`,;]+/gi, "$1[REDACTED]"],
  [/((?:postgres|postgresql|mysql|mongodb(?:\+srv)?|redis|amqp|mssql):\/\/[^:\s/]+:)[^\s/]+(@[^\s/]+)/gi, "$1[REDACTED]$2"],
];

export function redactText(input) {
  let out = String(input ?? "");
  for (const [regex, replacement] of PATTERNS) {
    out = out.replace(regex, replacement);
  }
  return out;
}

const isMain = Boolean(process.argv[1]) && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href;

if (isMain) {
  const args = process.argv.slice(2);
  if (args.includes("--help") || args.includes("-h")) {
    console.log("Usage: node redact.mjs <input-file> [--in-place] OR cat error.log | node redact.mjs");
    process.exit(0);
  }
  const inPlace = args.includes("--in-place");
  const fileArg = args.find((a) => !a.startsWith("--"));

  if (fileArg) {
    const raw = fs.readFileSync(fileArg, "utf8");
    const cleaned = redactText(raw);
    if (inPlace) {
      fs.writeFileSync(fileArg, cleaned, "utf8");
    } else {
      process.stdout.write(cleaned);
    }
  } else if (!process.stdin.isTTY) {
    const chunks = [];
    for await (const chunk of process.stdin) {
      chunks.push(chunk);
    }
    process.stdout.write(redactText(Buffer.concat(chunks).toString("utf8")));
  } else {
    console.error("Usage: node redact.mjs <file> [--in-place] OR pipe via stdin");
    process.exit(1);
  }
}
