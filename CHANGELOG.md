# Changelog

All notable changes to `bluger` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-23

### Added
- `skills/bluger/SKILL.md`: Core 4-step evidence-based debugging lifecycle (Evidence Collection, Architecture & Impact Tracing, Root-Cause Hypothesis & Minimal Fix, Verification & Reporting).
- `skills/bluger/references/root-cause-workflow.md`: Systematic guide for stack-trace triage, symptom vs. root-cause separation, `git diff` regression isolation, and `bluarc` impact tracing.
- `skills/bluger/references/report-template.md`: Standard report format for `blu-result/bluger/reports/debug (X).md`.
- `scripts/install.sh` and `scripts/install.ps1`: Cross-platform installers supporting `--scope`, `--agent`, `--target`, `--dry-run`, `--upgrade`, `--uninstall`, and `--help`, plus project `AGENTS.md`/`CLAUDE.md` sync.
- `tests/scenarios/root-cause-trace.md`: End-to-end validation scenario for root-cause tracing, minimal patching, and honest verification reporting.
