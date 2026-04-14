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

echo "Syncing content workflow workspace -> opencode"

copy_if_exists "$WORKSPACE_ROOT/commands/content-new.md" "$OPENCODE_ROOT/commands/content-new.md"
copy_if_exists "$WORKSPACE_ROOT/commands/content-init.md" "$OPENCODE_ROOT/commands/content-init.md"
copy_if_exists "$WORKSPACE_ROOT/commands/content-continue.md" "$OPENCODE_ROOT/commands/content-continue.md"
copy_if_exists "$WORKSPACE_ROOT/commands/content-ff.md" "$OPENCODE_ROOT/commands/content-ff.md"
copy_if_exists "$WORKSPACE_ROOT/commands/content-profile.md" "$OPENCODE_ROOT/commands/content-profile.md"

copy_if_exists "$WORKSPACE_ROOT/prompts/content/orchestrator.md" "$OPENCODE_ROOT/prompts/content/orchestrator.md"
copy_if_exists "$WORKSPACE_ROOT/prompts/content/init.md" "$OPENCODE_ROOT/prompts/content/init.md"
copy_if_exists "$WORKSPACE_ROOT/prompts/content/scan.md" "$OPENCODE_ROOT/prompts/content/scan.md"
copy_if_exists "$WORKSPACE_ROOT/prompts/content/ideate.md" "$OPENCODE_ROOT/prompts/content/ideate.md"
copy_if_exists "$WORKSPACE_ROOT/prompts/content/draft.md" "$OPENCODE_ROOT/prompts/content/draft.md"
copy_if_exists "$WORKSPACE_ROOT/prompts/content/publish.md" "$OPENCODE_ROOT/prompts/content/publish.md"
copy_if_exists "$WORKSPACE_ROOT/prompts/content/profile.md" "$OPENCODE_ROOT/prompts/content/profile.md"

copy_if_exists "$WORKSPACE_ROOT/skills/content-init" "$OPENCODE_ROOT/skills/content-init"
copy_if_exists "$WORKSPACE_ROOT/skills/content-scan" "$OPENCODE_ROOT/skills/content-scan"
copy_if_exists "$WORKSPACE_ROOT/skills/content-ideate" "$OPENCODE_ROOT/skills/content-ideate"
copy_if_exists "$WORKSPACE_ROOT/skills/content-draft" "$OPENCODE_ROOT/skills/content-draft"
copy_if_exists "$WORKSPACE_ROOT/skills/content-publish" "$OPENCODE_ROOT/skills/content-publish"
copy_if_exists "$WORKSPACE_ROOT/skills/content-profile" "$OPENCODE_ROOT/skills/content-profile"
copy_if_exists "$WORKSPACE_ROOT/skills/_shared/content-phase-common.md" "$OPENCODE_ROOT/skills/_shared/content-phase-common.md"

if [[ -d "$WORKSPACE_ROOT/docs/content-workflow" ]]; then
  mkdir -p "$OPENCODE_ROOT/docs"
  rm -rf "$OPENCODE_ROOT/docs/content-workflow"
  cp -r "$WORKSPACE_ROOT/docs/content-workflow" "$OPENCODE_ROOT/docs/content-workflow"
fi

copy_if_exists "$WORKSPACE_ROOT/opencode.json" "$OPENCODE_ROOT/opencode.json"

echo "Done. Files copied into $OPENCODE_ROOT"
