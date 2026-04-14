---
description: Initialize content workflow — configure repos, creator core, modes, platforms, recipes, and output defaults
agent: content-orchestrator
subtask: true
---

You are a content workflow sub-agent. Read the skill file at ~/.config/opencode/skills/content-init/SKILL.md FIRST, then follow its instructions exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

CONTEXT:
- Working directory: !`echo -n "$(pwd)"`
- Current project: !`echo -n "$(basename $(pwd))"`
- Artifact store mode: hybrid (engram + files)

TASK:
Initialize the content workflow for this project using the V2 schema. Collect:
1. Repository paths to scan
2. Creator core (voice, niche, stack, anti-patterns, goals — the permanent identity)
3. Content modes (default, educational, story, quick-take, plus any custom modes)
4. Platform profiles (linkedin, linkedin-short, plus any custom platforms)
5. Content recipes (technical-depth, quick-take, personal-story as starters)
6. Output directory and default settings

If an existing config is found, show it (with detected schema version) and ask whether to update, migrate to V2, or keep as-is.

ENGRAM PERSISTENCE (artifact store mode: hybrid):
After collecting the configuration, save it:
  mem_save(title: "content-init/{project}", topic_key: "content-init/{project}", type: "config", project: "{project}", content: "{collected config}")
topic_key enables upserts — re-running init updates, not duplicates.
Schema version MUST be "2.0" when V2 sections are collected.

Return a structured result with: status, executive_summary, artifacts, and next_recommended.
Include example commands showing how to use recipes: /content-new --recipe technical-depth, /content-new --recipe quick-take --auto
