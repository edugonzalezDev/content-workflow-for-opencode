#!/usr/bin/env bash
set -euo pipefail

WORKSPACE_ROOT="/srv/workspaces/content-workflow-for-opencode"
OPENCODE_ROOT="/home/lab/.config/opencode"

copy_if_exists() {
  local source_path="$1"
  local target_path="$2"

  if [[ -e "$source_path" ]]; then
    mkdir -p "$(dirname "$target_path")"
    cp -r "$source_path" "$target_path"
  fi
}

echo "Syncing opencode -> content workflow workspace"

copy_if_exists "$OPENCODE_ROOT/commands/content-new.md" "$WORKSPACE_ROOT/commands/content-new.md"
copy_if_exists "$OPENCODE_ROOT/commands/content-init.md" "$WORKSPACE_ROOT/commands/content-init.md"
copy_if_exists "$OPENCODE_ROOT/commands/content-continue.md" "$WORKSPACE_ROOT/commands/content-continue.md"
copy_if_exists "$OPENCODE_ROOT/commands/content-ff.md" "$WORKSPACE_ROOT/commands/content-ff.md"
copy_if_exists "$OPENCODE_ROOT/commands/content-profile.md" "$WORKSPACE_ROOT/commands/content-profile.md"

copy_if_exists "$OPENCODE_ROOT/prompts/content/orchestrator.md" "$WORKSPACE_ROOT/prompts/content/orchestrator.md"
copy_if_exists "$OPENCODE_ROOT/prompts/content/init.md" "$WORKSPACE_ROOT/prompts/content/init.md"
copy_if_exists "$OPENCODE_ROOT/prompts/content/scan.md" "$WORKSPACE_ROOT/prompts/content/scan.md"
copy_if_exists "$OPENCODE_ROOT/prompts/content/ideate.md" "$WORKSPACE_ROOT/prompts/content/ideate.md"
copy_if_exists "$OPENCODE_ROOT/prompts/content/draft.md" "$WORKSPACE_ROOT/prompts/content/draft.md"
copy_if_exists "$OPENCODE_ROOT/prompts/content/publish.md" "$WORKSPACE_ROOT/prompts/content/publish.md"
copy_if_exists "$OPENCODE_ROOT/prompts/content/profile.md" "$WORKSPACE_ROOT/prompts/content/profile.md"

copy_if_exists "$OPENCODE_ROOT/skills/content-init" "$WORKSPACE_ROOT/skills/content-init"
copy_if_exists "$OPENCODE_ROOT/skills/content-scan" "$WORKSPACE_ROOT/skills/content-scan"
copy_if_exists "$OPENCODE_ROOT/skills/content-ideate" "$WORKSPACE_ROOT/skills/content-ideate"
copy_if_exists "$OPENCODE_ROOT/skills/content-draft" "$WORKSPACE_ROOT/skills/content-draft"
copy_if_exists "$OPENCODE_ROOT/skills/content-publish" "$WORKSPACE_ROOT/skills/content-publish"
copy_if_exists "$OPENCODE_ROOT/skills/content-profile" "$WORKSPACE_ROOT/skills/content-profile"
copy_if_exists "$OPENCODE_ROOT/skills/_shared/content-phase-common.md" "$WORKSPACE_ROOT/skills/_shared/content-phase-common.md"

if [[ -d "$OPENCODE_ROOT/docs/content-workflow" ]]; then
  mkdir -p "$WORKSPACE_ROOT/docs"
  rm -rf "$WORKSPACE_ROOT/docs/content-workflow"
  cp -r "$OPENCODE_ROOT/docs/content-workflow" "$WORKSPACE_ROOT/docs/content-workflow"
fi

copy_if_exists "$OPENCODE_ROOT/opencode.json" "$WORKSPACE_ROOT/opencode.json"

echo "Done. Files copied into $WORKSPACE_ROOT"
