---
description: Start a new content generation cycle — scan repos, extract ideas, draft posts
agent: content-orchestrator
---

Follow the content orchestrator workflow for starting a new content cycle named "$ARGUMENTS".

WORKFLOW:
1. Run the init guard — check if content-init has been done for this project
2. If first invocation in session, ask startup questions: execution mode, time window, repos, cycle name, recipe/mode
3. Resolve V2 recipe/mode/platform from inline args (precedence: --recipe → --mode → --platform → defaults)
4. Create cycle state in engram (include active_recipe, active_mode, active_platforms, config_version)
5. Launch content-scan sub-agent to scan repo activity
6. Launch content-ideate sub-agent to extract content ideas (inject resolved creator config + mode + recipe)
7. Launch content-draft sub-agent to generate post drafts (inject resolved creator config + mode + recipe)
8. Launch content-publish sub-agent to save/publish approved drafts (inject resolved creator config + platforms)

In Interactive mode: pause between each phase, show summary, ask to continue.
In Automatic mode: run all phases back-to-back, show final result.

CONTEXT:
- Working directory: !`echo -n "$(pwd)"`
- Current project: !`echo -n "$(basename $(pwd))"`
- Cycle name: $ARGUMENTS
- Artifact store mode: hybrid

INLINE ARGS (optional — skip corresponding startup questions if provided):
- `--window <duration>` → time window (e.g., 3d, 1w, 2w)
- `--repos <comma-separated>` → specific repos to scan
- `--name <cycle-name>` → custom cycle name (overrides $ARGUMENTS)
- `--auto` → automatic mode (skip mode question)
- `--interactive` → interactive mode (skip mode question)
- `--recipe <id>` → activate a content recipe (e.g., technical-depth, quick-take, personal-story)
- `--mode <id>` → override the active content mode (e.g., educational, story, quick-take, default)
- `--platform <id>` → target a specific platform profile (e.g., linkedin, linkedin-short)

V2 RESOLUTION PRECEDENCE (apply after collecting args):
- recipe (--recipe) → determines mode + platforms + angles + constraints if recipe is found
- mode (--mode) → overrides recipe's mode if both provided; used directly if no recipe
- platform (--platform) → overrides all platform choices
- defaults: mode="default", platform="linkedin"
- If config is V1.1 (no creator_core): skip recipe/mode/platform resolution; use V1.1 forwarding

STARTUP QUESTIONS (ask if corresponding inline arg NOT provided):
1. Mode: Interactive or Automatic?
2. Time window (default: 1 week)?
3. Repos: all or specific?
4. Cycle name (default: YYYY-MM-DD)?
5. Recipe/Mode: use a recipe? (show available recipes from config; or 'none' for default mode)

ENGRAM NOTE:
Sub-agents handle persistence automatically. Each phase saves its artifact to engram with topic_key "content/{cycle}/{type}" where type is: scan, ideas, drafts, published.
Cycle state is tracked at topic_key "content/{cycle}/state" and includes V2 fields: active_recipe, active_mode, active_platforms, config_version.

CREATOR CONFIG FORWARDING:
When launching ideate, draft, or publish sub-agents:
- V2 config: inject ## Creator Core, ## Active Mode, ## Active Recipe, ## Platform Profiles
- V1.1 config: inject ## Creator Profile, ## Platforms Config (+ note about V2 upgrade)
This is MANDATORY — without it, posts will be off-brand.

Read the orchestrator instructions at ~/.config/opencode/prompts/content/orchestrator.md to coordinate this workflow.
Do NOT execute phase work inline — delegate to sub-agents.
