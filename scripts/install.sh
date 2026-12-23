#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/YotaGod/bluger"
REPO_RAW_BASE="${BLUGER_RAW_BASE:-https://raw.githubusercontent.com/YotaGod/bluger/main}"
SCOPE="global"
AGENT="all"
CUSTOM_TARGET=""
DRY_RUN=false
UPGRADE=false
UNINSTALL=false

usage() {
  cat <<'EOF'
bluger installer (Linux/macOS)

Usage:
  curl -fsSL https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.sh | bash
  install.sh [options]

Options:
  --scope <project|global>
      Install into current project or user home (default: global)
  --agent <all|every|codex|claude|antigravity|cursor|windsurf|copilot|cline|gemini|opencode|universal>
      Target AI agent directory (default: all; 'universal' = .agents; 'every' = all IDEs + all rule files)
  --target <dir>
      Install into a custom target directory (overrides --agent)
  --dry-run
      Show planned actions without writing files
  --upgrade
      Overwrite existing bluger skill files and clean stale files
  --uninstall
      Remove installed bluger skill files for selected scope/agent
  --help
      Show this help message

Repository:
  https://github.com/YotaGod/bluger
EOF
}

require_value() {
  local flag="$1"
  local value="${2:-}"
  if [[ -z "$value" || "$value" == --* ]]; then
    echo "Missing value for $flag" >&2
    usage
    exit 1
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scope)
      require_value "$1" "${2:-}"
      SCOPE="$2"
      shift 2
      ;;
    --scope=*)
      SCOPE="${1#*=}"
      shift
      ;;
    --agent)
      require_value "$1" "${2:-}"
      AGENT="$2"
      shift 2
      ;;
    --agent=*)
      AGENT="${1#*=}"
      shift
      ;;
    --target)
      require_value "$1" "${2:-}"
      CUSTOM_TARGET="$2"
      shift 2
      ;;
    --target=*)
      CUSTOM_TARGET="${1#*=}"
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --upgrade)
      UPGRADE=true
      shift
      ;;
    --uninstall)
      UNINSTALL=true
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

case "$SCOPE" in
  project|global) ;;
  *)
    echo "Invalid --scope '$SCOPE'. Must be 'project' or 'global'." >&2
    exit 1
    ;;
esac

case "$AGENT" in
  all|every|codex|claude|antigravity|cursor|windsurf|copilot|cline|gemini|opencode|universal) ;;
  *)
    echo "Invalid --agent '$AGENT'." >&2
    exit 1
    ;;
esac

SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"
fi

LOCAL_SKILL_DIR=""
if [[ "${BLUGER_FORCE_REMOTE:-0}" != "1" ]]; then
  for cand in "${SCRIPT_DIR:+$SCRIPT_DIR/skills/bluger}" "${SCRIPT_DIR:+$SCRIPT_DIR/../skills/bluger}" "$(pwd)/skills/bluger"; do
    if [[ -n "$cand" && -f "$cand/SKILL.md" ]]; then
      LOCAL_SKILL_DIR="$cand"
      break
    fi
  done
fi

USE_LOCAL=false
if [[ -n "$LOCAL_SKILL_DIR" ]]; then
  USE_LOCAL=true
fi

FILES=(
  "SKILL.md"
  "references/root-cause-workflow.md"
  "references/stack-playbooks.md"
  "references/report-template.md"
  "references/zero-cli-prompt.md"
  "scripts/README.md"
  "scripts/redact.mjs"
  "scripts/next-report-path.mjs"
  "scripts/validate-report.mjs"
  "scripts/build-report.mjs"
  "scripts/mcp_server.mjs"
  "scripts/bluger_cli.py"
)

get_targets() {
  if [[ -n "$CUSTOM_TARGET" ]]; then
    printf '%s\n' "$CUSTOM_TARGET"
    return 0
  fi

  local targets=()
  if [[ "$SCOPE" == "project" ]]; then
    if [[ "$AGENT" == "every" ]]; then
      targets=(".codex/skills/bluger" ".claude/skills/bluger" ".agent/skills/bluger" ".cursor/skills/bluger" ".windsurf/skills/bluger" ".github/skills/bluger" ".cline/skills/bluger" ".gemini/skills/bluger" ".opencode/skills/bluger" ".agents/skills/bluger")
    elif [[ "$AGENT" == "all" ]]; then
      targets+=(".agents/skills/bluger")
      if [[ -d ".codex" ]]; then targets+=(".codex/skills/bluger"); fi
      if [[ -d ".claude" ]]; then targets+=(".claude/skills/bluger"); fi
      if [[ -d ".agent" ]]; then targets+=(".agent/skills/bluger"); fi
      if [[ -d ".cursor" ]] || [[ -f ".cursorrules" ]]; then targets+=(".cursor/skills/bluger"); fi
      if [[ -d ".windsurf" ]] || [[ -f ".windsurfrules" ]]; then targets+=(".windsurf/skills/bluger"); fi
      if [[ -d ".github" ]]; then targets+=(".github/skills/bluger"); fi
      if [[ -d ".cline" ]] || [[ -f ".clinerules" ]] || [[ -f ".roomodes" ]]; then targets+=(".cline/skills/bluger"); fi
      if [[ -d ".gemini" ]] || [[ -f "GEMINI.md" ]]; then targets+=(".gemini/skills/bluger"); fi
      if [[ -d ".opencode" ]]; then targets+=(".opencode/skills/bluger"); fi
    else
      if [[ "$AGENT" == "codex" ]]; then targets+=(".codex/skills/bluger"); fi
      if [[ "$AGENT" == "claude" ]]; then targets+=(".claude/skills/bluger"); fi
      if [[ "$AGENT" == "antigravity" ]]; then targets+=(".agent/skills/bluger"); fi
      if [[ "$AGENT" == "cursor" ]]; then targets+=(".cursor/skills/bluger"); fi
      if [[ "$AGENT" == "windsurf" ]]; then targets+=(".windsurf/skills/bluger"); fi
      if [[ "$AGENT" == "copilot" ]]; then targets+=(".github/skills/bluger"); fi
      if [[ "$AGENT" == "cline" ]]; then targets+=(".cline/skills/bluger"); fi
      if [[ "$AGENT" == "gemini" ]]; then targets+=(".gemini/skills/bluger"); fi
      if [[ "$AGENT" == "opencode" ]]; then targets+=(".opencode/skills/bluger"); fi
      if [[ "$AGENT" == "universal" ]]; then targets+=(".agents/skills/bluger"); fi
    fi
  else
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "codex" ]]; then targets+=("$HOME/.codex/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "claude" ]]; then targets+=("$HOME/.claude/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "antigravity" ]]; then targets+=("$HOME/.gemini/antigravity/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "cursor" ]]; then targets+=("$HOME/.cursor/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "windsurf" ]]; then targets+=("$HOME/.codeium/windsurf/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "copilot" ]]; then targets+=("$HOME/.copilot/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "cline" ]]; then targets+=("$HOME/.cline/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "gemini" ]]; then targets+=("$HOME/.gemini/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "opencode" ]]; then targets+=("$HOME/.config/opencode/skills/bluger"); fi
    if [[ "$AGENT" == "all" || "$AGENT" == "every" || "$AGENT" == "universal" ]]; then targets+=("$HOME/.agents/skills/bluger"); fi
  fi
  printf '%s\n' "${targets[@]}"
}

stage_files() {
  local staging_dir="$1"
  for rel_file in "${FILES[@]}"; do
    local stage_file="$staging_dir/$rel_file"
    mkdir -p "$(dirname "$stage_file")"
    if [[ "$USE_LOCAL" == true ]]; then
      cp -f "$LOCAL_SKILL_DIR/$rel_file" "$stage_file"
    else
      if ! curl -fsSL "$REPO_RAW_BASE/skills/bluger/$rel_file" -o "$stage_file"; then
        echo "Error: Failed to download $REPO_RAW_BASE/skills/bluger/$rel_file" >&2
        return 1
      fi
    fi

    if [[ ! -s "$stage_file" ]]; then
      echo "Error: Staged file is missing or empty: $rel_file" >&2
      return 1
    fi
  done

  if [[ ! -s "$staging_dir/SKILL.md" ]]; then
    echo "Error: Staged SKILL.md verification failed" >&2
    return 1
  fi
}

is_bluger_owned_dir() {
  local dir="$1"
  [[ -f "$dir/SKILL.md" ]] && grep -qE '^name:[[:space:]]*bluger[[:space:]]*$' "$dir/SKILL.md"
}

dir_has_entries() {
  local dir="$1"
  [[ -d "$dir" ]] && [[ -n "$(ls -A "$dir" 2>/dev/null)" ]]
}

install_to_target() {
  local target_dir="$1"
  echo "Installing bluger -> $target_dir"

  if [[ -e "$target_dir" && ! -d "$target_dir" ]] || [[ -L "$target_dir" && ! -d "$target_dir" ]]; then
    echo "Error: Target '$target_dir' exists and is not a directory." >&2
    return 1
  fi

  if is_bluger_owned_dir "$target_dir" && [[ "$UPGRADE" == false ]]; then
    echo "  [skip] $target_dir/SKILL.md already exists (use --upgrade to overwrite)"
    return 0
  fi

  if dir_has_entries "$target_dir" && ! is_bluger_owned_dir "$target_dir"; then
    echo "Error: Refusing to overwrite non-empty directory '$target_dir' not owned by bluger." >&2
    return 1
  fi

  if [[ "$DRY_RUN" == true ]]; then
    for rel_file in "${FILES[@]}"; do
      echo "  [dry-run] write $target_dir/$rel_file"
    done
    return 0
  fi

  local staging_dir backup_dir=""
  staging_dir="$(mktemp -d)"

  if ! stage_files "$staging_dir"; then
    rm -rf "$staging_dir"
    echo "  [error] Aborted installation for $target_dir; target left untouched." >&2
    return 1
  fi

  if [[ -d "$target_dir" ]]; then
    backup_dir="$(mktemp -d)"
    cp -R "$target_dir/." "$backup_dir/"
    rm -rf "$target_dir"
  fi

  if ! (mkdir -p "$target_dir" && cp -R "$staging_dir/." "$target_dir/"); then
    rm -rf "$target_dir"
    if [[ -n "$backup_dir" && -d "$backup_dir" ]]; then
      mkdir -p "$target_dir"
      cp -R "$backup_dir/." "$target_dir/"
      rm -rf "$backup_dir"
    fi
    rm -rf "$staging_dir"
    echo "  [error] Swap failed for $target_dir; restored previous state." >&2
    return 1
  fi

  [[ -n "$backup_dir" ]] && rm -rf "$backup_dir"
  rm -rf "$staging_dir"

  for rel_file in "${FILES[@]}"; do
    echo "  [ok] $target_dir/$rel_file"
  done
}

uninstall_target() {
  local target_dir="$1"
  echo "Uninstalling bluger -> $target_dir"

  if [[ -e "$target_dir" && ! -d "$target_dir" ]] || [[ -L "$target_dir" && ! -d "$target_dir" ]]; then
    echo "Error: Refusing to remove '$target_dir' because it is not a directory." >&2
    return 1
  fi

  if [[ ! -d "$target_dir" ]]; then
    echo "  [skip] $target_dir does not exist"
    return 0
  fi

  if dir_has_entries "$target_dir" && ! is_bluger_owned_dir "$target_dir"; then
    echo "Error: Refusing to remove non-empty directory '$target_dir' not owned by bluger." >&2
    return 1
  fi

  if [[ "$DRY_RUN" == true ]]; then
    echo "  [dry-run] remove $target_dir"
    return 0
  fi

  rm -rf "$target_dir"
  echo "  [ok] removed $target_dir"
}

remove_bluger_block_in_place() {
  local file="$1"
  [[ -f "$file" ]] || return 0
  grep -qF "<!-- bluger:start -->" "$file" || return 0

  if [[ "$DRY_RUN" == true ]]; then
    echo "  [dry-run] remove bluger block from $file"
    return 0
  fi

  local had_created_marker=false
  if grep -qF "<!-- bluger:created -->" "$file"; then
    had_created_marker=true
  fi

  local tmp_file
  tmp_file="$(mktemp)"
  awk '
    /<!-- bluger:start -->/ { skip=1; next }
    /<!-- bluger:end -->/ { skip=0; next }
    !skip { print }
  ' "$file" > "$tmp_file"

  local check_file="$tmp_file"
  if [[ "$file" == *bluger.mdc ]]; then
    local no_fm
    no_fm="$(mktemp)"
    awk 'NR==1 && /^---$/ { fm=1; next } fm && /^---$/ { fm=0; next } !fm { print }' "$tmp_file" > "$no_fm"
    if [[ "$had_created_marker" == true ]] && [[ -z "$(tr -d '[:space:]' < "$no_fm")" ]]; then
      rm -f "$no_fm" "$tmp_file" "$file"
      echo "  [ok] removed installer-created $file"
      return 0
    fi
    rm -f "$no_fm"
  elif [[ "$had_created_marker" == true ]] && [[ -z "$(tr -d '[:space:]' < "$check_file")" ]]; then
    rm -f "$tmp_file" "$file"
    echo "  [ok] removed installer-created $file"
    return 0
  fi

  cat "$tmp_file" > "$file"
  rm -f "$tmp_file"
  echo "  [ok] removed bluger block from $file"
}

sync_instruction_file() {
  local file="$1"
  local paths_text="$2"
  local frontmatter="${3:-}"

  if [[ -z "$paths_text" ]]; then
    remove_bluger_block_in_place "$file"
    return 0
  fi

  local created_marker=""
  if [[ ! -f "$file" ]] || grep -qF "<!-- bluger:created -->" "$file"; then
    created_marker=$'\n<!-- bluger:created -->'
  fi

  local block
  block=$(cat <<EOF
<!-- bluger:start -->${created_marker}
## bluger - Evidence-Based Root-Cause & Impact Tracing Skill
- Use the \`bluger\` skill (${paths_text}) to investigate bugs, failed tests, and regressions across any language/framework using error logs, \`git diff\` (or recent files), data flow, and \`bluarc\` architecture maps, and save verified reports to \`blu-result/bluger/reports/debug (X).md\`.
- Always cite \`file:line\` evidence, apply minimal targeted fixes without breaking unrelated features, and re-run failing scenarios honestly.
<!-- bluger:end -->
EOF
)

  if [[ "$DRY_RUN" == true ]]; then
    echo "  [dry-run] sync bluger block in $file ($paths_text)"
    return 0
  fi

  if [[ -f "$file" ]]; then
    if grep -qF "<!-- bluger:start -->" "$file"; then
      local tmp_file
      tmp_file="$(mktemp)"
      awk -v new_block="$block" '
        /<!-- bluger:start -->/ { print new_block; skip=1; next }
        /<!-- bluger:end -->/ { skip=0; next }
        !skip { print }
      ' "$file" > "$tmp_file"
      cat "$tmp_file" > "$file"
      rm -f "$tmp_file"
    else
      printf '\n%s\n' "$block" >> "$file"
    fi
  else
    mkdir -p "$(dirname "$file")"
    printf '%s%s\n' "$frontmatter" "$block" > "$file"
  fi
  echo "  [ok] synced $file"
}

collect_installed_agents_md_paths() {
  local items=()
  if [[ -f ".codex/skills/bluger/SKILL.md" ]]; then items+=("\`.codex/skills/bluger/SKILL.md\`"); fi
  if [[ -f ".agent/skills/bluger/SKILL.md" ]]; then items+=("\`.agent/skills/bluger/SKILL.md\`"); fi
  if [[ -f ".cursor/skills/bluger/SKILL.md" ]]; then items+=("\`.cursor/skills/bluger/SKILL.md\`"); fi
  if [[ -f ".windsurf/skills/bluger/SKILL.md" ]]; then items+=("\`.windsurf/skills/bluger/SKILL.md\`"); fi
  if [[ -f ".cline/skills/bluger/SKILL.md" ]]; then items+=("\`.cline/skills/bluger/SKILL.md\`"); fi
  if [[ -f ".opencode/skills/bluger/SKILL.md" ]]; then items+=("\`.opencode/skills/bluger/SKILL.md\`"); fi
  if [[ -f ".agents/skills/bluger/SKILL.md" ]]; then items+=("\`.agents/skills/bluger/SKILL.md\`"); fi

  local out=""
  local item
  for item in "${items[@]}"; do
    if [[ -n "$out" ]]; then
      out+=", $item"
    else
      out="$item"
    fi
  done
  echo "$out"
}

sync_all_project_instructions() {
  local cursor_header=$'---\ndescription: bluger evidence-based root-cause debugging rules\nglobs:\nalwaysApply: true\n---\n\n'
  local agents_paths claude_paths copilot_paths cursor_paths windsurf_paths cline_paths gemini_paths

  agents_paths="$(collect_installed_agents_md_paths)"
  claude_paths=""; if [[ -f ".claude/skills/bluger/SKILL.md" ]]; then claude_paths="\`.claude/skills/bluger/SKILL.md\`"; fi
  copilot_paths=""; if [[ -f ".github/skills/bluger/SKILL.md" ]]; then copilot_paths="\`.github/skills/bluger/SKILL.md\`"; fi

  cursor_paths=""
  if [[ -f ".cursor/skills/bluger/SKILL.md" ]]; then
    cursor_paths="\`.cursor/skills/bluger/SKILL.md\`"
  elif [[ "$UNINSTALL" != true && "$AGENT" == "every" ]]; then
    cursor_paths="\`.agents/skills/bluger/SKILL.md\`"
  fi

  windsurf_paths=""
  if [[ -f ".windsurf/skills/bluger/SKILL.md" ]]; then
    windsurf_paths="\`.windsurf/skills/bluger/SKILL.md\`"
  elif [[ "$UNINSTALL" != true && "$AGENT" == "every" ]]; then
    windsurf_paths="\`.agents/skills/bluger/SKILL.md\`"
  fi

  cline_paths=""
  if [[ -f ".cline/skills/bluger/SKILL.md" ]]; then
    cline_paths="\`.cline/skills/bluger/SKILL.md\`"
  elif [[ "$UNINSTALL" != true && "$AGENT" == "every" ]]; then
    cline_paths="\`.agents/skills/bluger/SKILL.md\`"
  fi

  gemini_paths=""
  if [[ -f ".gemini/skills/bluger/SKILL.md" ]]; then
    gemini_paths="\`.gemini/skills/bluger/SKILL.md\`"
  elif [[ -f ".agent/skills/bluger/SKILL.md" ]]; then
    gemini_paths="\`.agent/skills/bluger/SKILL.md\`"
  elif [[ "$UNINSTALL" != true && "$AGENT" == "every" ]]; then
    gemini_paths="\`.agents/skills/bluger/SKILL.md\`"
  fi

  if [[ "$UNINSTALL" == true ]]; then
    sync_instruction_file "AGENTS.md" "$agents_paths"
    sync_instruction_file "CLAUDE.md" "$claude_paths"
    sync_instruction_file ".github/copilot-instructions.md" "$copilot_paths"
    sync_instruction_file ".cursor/rules/bluger.mdc" "$cursor_paths"
    sync_instruction_file ".windsurfrules" "$windsurf_paths"
    sync_instruction_file ".clinerules" "$cline_paths"
    sync_instruction_file "GEMINI.md" "$gemini_paths"
    return 0
  fi

  if [[ -n "$agents_paths" || -f "AGENTS.md" ]]; then sync_instruction_file "AGENTS.md" "$agents_paths"; fi
  if [[ -n "$claude_paths" || -f "CLAUDE.md" ]]; then sync_instruction_file "CLAUDE.md" "$claude_paths"; fi
  if [[ -n "$copilot_paths" || -f ".github/copilot-instructions.md" ]]; then sync_instruction_file ".github/copilot-instructions.md" "$copilot_paths"; fi
  if [[ -n "$cursor_paths" || -f ".cursor/rules/bluger.mdc" ]]; then sync_instruction_file ".cursor/rules/bluger.mdc" "$cursor_paths" "$cursor_header"; fi
  if [[ -n "$windsurf_paths" || -f ".windsurfrules" ]]; then sync_instruction_file ".windsurfrules" "$windsurf_paths"; fi
  if [[ -n "$cline_paths" || -f ".clinerules" ]]; then sync_instruction_file ".clinerules" "$cline_paths"; fi
  if [[ -n "$gemini_paths" || -f "GEMINI.md" ]]; then sync_instruction_file "GEMINI.md" "$gemini_paths"; fi
}

if [[ "$UNINSTALL" == true ]]; then
  while IFS= read -r target; do
    if [[ -n "$target" ]]; then uninstall_target "$target"; fi
  done < <(get_targets)

  if [[ "$SCOPE" == "project" && -z "$CUSTOM_TARGET" ]]; then
    sync_all_project_instructions
  fi

  echo "Done ($REPO_URL)."
  exit 0
fi

while IFS= read -r target; do
  if [[ -n "$target" ]]; then install_to_target "$target"; fi
done < <(get_targets)

if [[ "$SCOPE" == "project" && -z "$CUSTOM_TARGET" ]]; then
  echo "Syncing project agent instruction files..."
  sync_all_project_instructions
fi

echo "Done ($REPO_URL)."
