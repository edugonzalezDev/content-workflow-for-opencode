---
description: Fast-forward all remaining content phases — run everything to publish
agent: content-orchestrator
---

Follow the content orchestrator workflow to fast-forward all remaining phases for cycle "$ARGUMENTS".

WORKFLOW:
Run these sub-agents in sequence from the current state to completion:
1. Recover cycle state from engram (active_recipe, active_mode, active_platforms, config_version)
2. content-scan — scan repo activity (if not done)
3. content-ideate — extract content ideas with resolved V2 config (if not done)
4. content-draft — generate post drafts with resolved V2 config (if not done)
5. content-publish — save/publish approved posts with resolved V2 config (if not done)

Present a combined summary after ALL phases complete (not between each one).
This is equivalent to automatic mode — no pausing between phases.

CONTEXT:
- Working directory: !`echo -n "$(pwd)"`
- Current project: !`echo -n "$(basename $(pwd))"`
- Cycle name: $ARGUMENTS
- Artifact store mode: hybrid

V2 CONTEXT:
Recover active_recipe, active_mode, active_platforms from cycle state. If state is missing, use defaults.
Forward full V2 creator config (creator_core + active_mode + active_recipe + platform_profiles) to
text-generating sub-agents (ideate, draft, publish).

ENGRAM NOTE:
Check cycle state first: mem_search(query: "content/$ARGUMENTS/state", project: "{project}") to determine which phases are already complete and recover V2 context.
Sub-agents handle persistence automatically. Each phase saves its artifact with topic_key "content/$ARGUMENTS/{type}".

Read the orchestrator instructions at ~/.config/opencode/prompts/content/orchestrator.md to coordinate this workflow.
Do NOT execute phase work inline — delegate to sub-agents.
