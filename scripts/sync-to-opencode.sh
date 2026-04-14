#!/usr/bin/env bash
set -euo pipefail

# Resolve paths relative to this script — works regardless of where you call it from
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$WORKSPACE_ROOT/opencode"
OPENCODE_ROOT="/home/lab/.config/opencode"

# ── helpers ──────────────────────────────────────────────────────────────────

copy_if_exists() {
  local src="$1"
  local dst="$2"
  if [[ -e "$src" ]]; then
    mkdir -p "$(dirname "$dst")"
    cp -r "$src" "$dst"
    echo "  copied: $(realpath --relative-to="$WORKSPACE_ROOT" "$src") → $dst"
  else
    echo "  skip (not found): $src"
  fi
}

# Merges only the content-* agents from $SRC/opencode.json into the destination
# opencode.json. All other keys in the destination are preserved.
merge_agents_into_opencode_json() {
  local src_json="$SRC/opencode.json"
  local dst_json="$OPENCODE_ROOT/opencode.json"

  if [[ ! -f "$src_json" ]]; then
    echo "  skip opencode.json merge: $src_json not found"
    return
  fi

  if ! command -v jq &>/dev/null; then
    echo "  ERROR: jq is required for opencode.json merge but is not installed."
    echo "         Install it with: sudo apt install jq"
    exit 1
  fi

  # Extract only content-* agents from the source
  local content_agents
  content_agents=$(jq '.agent | with_entries(select(.key | startswith("content-")))' "$src_json")

  # Merge into destination: for each content-* key in source, set/replace in dst
  local updated
  updated=$(jq --argjson agents "$content_agents" '
    .agent = (.agent // {}) * $agents
  ' "$dst_json")

  echo "$updated" > "$dst_json"
  echo "  merged content-* agents into $dst_json"
}

# ── commands / prompts / skills / docs ───────────────────────────────────────

echo "Syncing content workflow workspace → opencode"
echo "  source : $SRC"
echo "  target : $OPENCODE_ROOT"
echo ""

echo "[commands]"
for cmd in content-new content-init content-continue content-ff content-profile; do
  copy_if_exists "$SRC/commands/$cmd.md" "$OPENCODE_ROOT/commands/$cmd.md"
done

echo ""
echo "[prompts]"
for phase in orchestrator init scan ideate draft publish profile image; do
  copy_if_exists "$SRC/prompts/content/$phase.md" "$OPENCODE_ROOT/prompts/content/$phase.md"
done

echo ""
echo "[skills]"
for skill in content-init content-scan content-ideate content-draft content-publish content-profile content-image; do
  if [[ -d "$SRC/skills/$skill" ]]; then
    mkdir -p "$OPENCODE_ROOT/skills/$skill"
    cp -r "$SRC/skills/$skill/." "$OPENCODE_ROOT/skills/$skill/"
    chmod -R u=rwX,g=rX,o=rX "$OPENCODE_ROOT/skills/$skill"
    echo "  copied: skills/$skill → $OPENCODE_ROOT/skills/$skill"
  else
    echo "  skip (not found): $SRC/skills/$skill"
  fi
done

# shared skill helpers
if [[ -f "$SRC/skills/_shared/content-phase-common.md" ]]; then
  mkdir -p "$OPENCODE_ROOT/skills/_shared"
  cp "$SRC/skills/_shared/content-phase-common.md" "$OPENCODE_ROOT/skills/_shared/content-phase-common.md"
  chmod u=rw,g=r,o=r "$OPENCODE_ROOT/skills/_shared/content-phase-common.md"
  echo "  copied: skills/_shared/content-phase-common.md"
fi

echo ""
echo "[docs]"
if [[ -d "$SRC/docs/content-workflow" ]]; then
  mkdir -p "$OPENCODE_ROOT/docs"
  rm -rf "$OPENCODE_ROOT/docs/content-workflow"
  cp -r "$SRC/docs/content-workflow" "$OPENCODE_ROOT/docs/content-workflow"
  echo "  copied: docs/content-workflow → $OPENCODE_ROOT/docs/content-workflow"
fi

echo ""
echo "[opencode.json — merge content-* agents only]"
merge_agents_into_opencode_json

echo ""
echo "Done."
