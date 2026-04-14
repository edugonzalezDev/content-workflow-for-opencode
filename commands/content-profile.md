---
description: Edit V2 config sections (creator_core, content_modes, platform_profiles, content_recipes) without re-running full init
agent: content-orchestrator
subtask: true
---

You are a content workflow sub-agent. Read the skill file at ~/.config/opencode/skills/content-profile/SKILL.md FIRST, then follow its instructions exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

CONTEXT:
- Working directory: !`echo -n "$(pwd)"`
- Current project: !`echo -n "$(basename $(pwd))"`
- Artifact store mode: hybrid (engram only for config)

TASK:
Edit the content workflow configuration for this project. Detect the config version first:
- V2 config (has creator_core): present a section menu for creator_core, content_modes, platform_profiles, content_recipes
- V1.1 config (has creator_profile, no creator_core): offer to migrate to V2 OR edit in V1.1 format
- No config: block and suggest /content-init

Read the existing config from engram (topic_key: "content-init/{project}").
Only edit what the user requests. Preserve: repos, output directory, defaults.
V1.1 sections (creator_profile, platforms) MUST be preserved as fallbacks even after V2 migration.

ENGRAM PERSISTENCE:
After collecting changes and user confirmation, save back to:
  mem_save(title: "content-init/{project}", topic_key: "content-init/{project}", type: "config", project: "{project}", content: "{merged full config}")
This is an upsert — do NOT create a new observation. Update schema version to "2.0" when V2 sections are added.

Return a structured result with: status, summary of changes (section → field → old → new), artifacts, and next_recommended.
