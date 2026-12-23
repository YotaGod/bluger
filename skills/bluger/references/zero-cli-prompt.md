# Zero-CLI & Universal Vibe-Coder Debugging Prompts

Use this guide when debugging inside **any AI coding tool without local helper scripts** — including browser-based builders (**Lovable, Bolt.new, v0, Replit Agent, Firebase Studio, ChatGPT, Claude Web**) as well as IDE assistants (**Cursor, Windsurf, Cline, Roo Code, GitHub Copilot, Aider, Zed, Trae, Kiro**).

> **Zero-CLI Guarantee**: `bluger` requires zero runtime tools or scripts. Any AI assistant that can read and write files (or inspect code pasted into chat) can run the full 4-step root-cause workflow directly.

---

## 1. Universal Custom Instruction (Copy-Paste to Any Tool)

Paste this block into your tool's **Custom Instructions / Project Rules / System Prompt**:

```markdown
<!-- bluger:start -->
## Evidence-Based Root-Cause Debugging (bluger Zero-CLI Protocol)
When debugging errors, failing tests, or regressions across ANY programming language or framework:

1. **EVIDENCE BEFORE EDITS**: Collect the exact error/stack trace, recent `git status`/`git diff` (or recently modified files if non-git), and existing reports (`blu-result/blupaw/reports/`, `blu-result/bluapi/reports/`) BEFORE editing any code.
2. **TRACE DATA FLOW & IMPACT**: Consult `blu-result/bluarc/codebase-map.md` (or `.agents/codebase-map.md`) if present, trace callers/consumers, and cite exact `file:line` evidence.
3. **FIX ROOT CAUSE, NEVER SYMPTOM**: Do not silence errors, relax assertions, or inflate timeouts arbitrarily. Apply a minimal, targeted patch preserving unrelated features. Ask before destructive DB/auth/contract changes.
4. **VERIFY & REPORT**: Re-run the exact failing scenario honestly (never fake passing results). Ensure `blu-result/` is in `.gitignore`, redact all secrets/API keys/tokens, and write `blu-result/bluger/reports/debug (N + 1).md` with the 5 standard sections (`Symptom / Error`, `Code Evidence & Investigation`, `Root Cause`, `Changes Made`, `Verification Results`).
<!-- bluger:end -->
```

---

## 2. Quick Vibe-Coder Chat Prompts

### Debug a screenshot or vague bug report
> *"Use bluger to investigate `<symptom or screenshot>`. Collect logs/git diff first, trace the full frontend -> API -> DB data flow with `file:line` evidence, fix the root cause minimally, verify honestly, and save the report to `blu-result/bluger/reports/debug (X).md`."*

### Fix a failing test without cheating
> *"Debug this failing test using bluger. Do NOT weaken assertions or increase timeouts—identify why the underlying code or state broke, fix the root cause, re-run the test + connected modules, and save a redacted debug report."*
