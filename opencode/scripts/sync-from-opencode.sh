#!/usr/bin/env bash
set -euo pipefail

# Resolve paths relative to this script — works regardless of where you call it from
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
DST="$WORKSPACE_ROOT/opencode"
OPENCODE_ROOT="/home/lab/.config/opencode"

# ── helpers ──────────────────────────────────────────────────────────────────

copy_if_exists() {
  local src="$1"
  local dst="$2"
  if [[ -e "$src" ]]; then
    mkdir -p "$(dirname "$dst")"
    cp -r "$src" "$dst"
    echo "  copied: $src → $(realpath --relative-to="$WORKSPACE_ROOT" "$dst")"
  else
    echo "  skip (not found): $src"
  fi
}

# Extracts only content-* agents from the Opencode opencode.json and writes
# a clean workspace opencode.json containing only those agents (no mcp, model,
# provider, permissions, or non-content agents).
extract_agents_from_opencode_json() {
  local src_json="$OPENCODE_ROOT/opencode.json"
  local dst_json="$DST/opencode.json"

  if [[ ! -f "$src_json" ]]; then
    echo "  skip opencode.json extract: $src_json not found"
    return
  fi

  if ! command -v jq &>/dev/null; then
    echo "  ERROR: jq is required for opencode.json extraction but is not installed."
    echo "         Install it with: sudo apt install jq"
    exit 1
  fi

  # Pull only content-* agents from source, merge into dst (preserving schema key)
  local content_agents
  content_agents=$(jq '.agent | with_entries(select(.key | startswith("content-")))' "$src_json")

  # Write a clean workspace JSON: schema + only content agents
  local schema
  schema=$(jq -r '.["$schema"] // "https://opencode.ai/config.json"' "$src_json")

  jq -n \
    --arg schema "$schema" \
    --argjson agents "$content_agents" \
    '{"$schema": $schema, "agent": $agents}' \
    > "$dst_json"

  echo "  extracted content-* agents from $src_json → $(realpath --relative-to="$WORKSPACE_ROOT" "$dst_json")"
}

# ── commands / prompts / skills / docs ───────────────────────────────────────

echo "Syncing opencode → content workflow workspace"
echo "  source : $OPENCODE_ROOT"
echo "  target : $DST"
echo ""

echo "[commands]"
for cmd in content-new content-init content-continue content-ff content-profile; do
  copy_if_exists "$OPENCODE_ROOT/commands/$cmd.md" "$DST/commands/$cmd.md"
done

echo ""
echo "[prompts]"
for phase in orchestrator init scan ideate draft publish profile; do
  copy_if_exists "$OPENCODE_ROOT/prompts/content/$phase.md" "$DST/prompts/content/$phase.md"
done

echo ""
echo "[skills]"
for skill in content-init content-scan content-ideate content-draft content-publish content-profile; do
  if [[ -d "$OPENCODE_ROOT/skills/$skill" ]]; then
    mkdir -p "$DST/skills/$skill"
    rm -rf "$DST/skills/$skill"
    cp -r "$OPENCODE_ROOT/skills/$skill" "$DST/skills/$skill"
    echo "  copied: $OPENCODE_ROOT/skills/$skill → skills/$skill"
  else
    echo "  skip (not found): $OPENCODE_ROOT/skills/$skill"
  fi
done

# shared skill helpers
if [[ -f "$OPENCODE_ROOT/skills/_shared/content-phase-common.md" ]]; then
  mkdir -p "$DST/skills/_shared"
  cp "$OPENCODE_ROOT/skills/_shared/content-phase-common.md" "$DST/skills/_shared/content-phase-common.md"
  echo "  copied: skills/_shared/content-phase-common.md"
fi

echo ""
echo "[docs]"
if [[ -d "$OPENCODE_ROOT/docs/content-workflow" ]]; then
  mkdir -p "$DST/docs"
  rm -rf "$DST/docs/content-workflow"
  cp -r "$OPENCODE_ROOT/docs/content-workflow" "$DST/docs/content-workflow"
  echo "  copied: docs/content-workflow → $DST/docs/content-workflow"
fi

echo ""
echo "[opencode.json — extract content-* agents only]"
extract_agents_from_opencode_json

echo ""
echo "Done."
