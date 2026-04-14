---
description: Continue the next pending phase in the current content cycle
agent: content-orchestrator
---

Follow the content orchestrator workflow to continue the active content cycle.

WORKFLOW:
1. Run the init guard — check if content-init has been done for this project
2. Check cycle state in engram (topic_key: "content/$ARGUMENTS/state") — recover active_recipe, active_mode, active_platforms, config_version
3. If no state found: check which artifacts exist (scan, ideas, drafts, published) to reconstruct state
4. Determine the next phase needed based on the dependency graph:
   content-scan → content-ideate → content-draft → content-publish
5. Load creator config from engram (content-init/{project}), detect version (V2 vs V1.1)
6. Launch the appropriate sub-agent for the next phase with full V2 context
7. Present the result and ask the user to proceed (if interactive mode)

CONTEXT:
- Working directory: !`echo -n "$(pwd)"`
- Current project: !`echo -n "$(basename $(pwd))"`
- Cycle name: $ARGUMENTS
- Artifact store mode: hybrid

V2 CONTEXT RECOVERY:
If cycle state exists, it contains active_recipe, active_mode, active_platforms from the original /content-new invocation.
Use this recovered context when forwarding config to text-generating sub-agents (ideate, draft, publish).

ENGRAM NOTE:
To check cycle state: mem_search(query: "content/$ARGUMENTS/state", project: "{project}").
To check which artifacts exist: mem_search for scan, ideas, drafts, published with cycle prefix.
Sub-agents handle persistence automatically with topic_key "content/$ARGUMENTS/{type}".

Read the orchestrator instructions at ~/.config/opencode/prompts/content/orchestrator.md to coordinate this workflow.
Do NOT execute phase work inline — delegate to sub-agents.
