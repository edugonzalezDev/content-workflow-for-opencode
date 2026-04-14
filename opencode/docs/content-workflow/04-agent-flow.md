# Content Workflow V2 — Agent Flow

This document describes how the orchestrator and sub-agents interact, what context is passed between phases, and how V2 config is resolved and forwarded.

## Orchestrator Role

The `content-orchestrator` agent is a COORDINATOR. It:
- Runs the init guard
- Asks startup questions / resolves inline flags
- Resolves the active recipe/mode/platform
- Delegates ALL real work to sub-agents
- Collects and synthesizes results
- Manages cycle state in engram

It does NOT write posts, scan repos, or analyze commits inline.

---

## Sub-Agent Launch Pattern

Each sub-agent is born fresh with NO memory. The orchestrator controls everything they know via the launch prompt.

### What Every Text-Generating Sub-Agent Receives

```
## Creator Core (V2) or Creator Profile (V1.1)
{full creator_core yaml — all fields}

## Active Mode
{mode_id}: {mode yaml — opening_strategy, tone_override, variant_strategies, preferred_length}

## Active Recipe (if applicable)
{recipe_id}: {recipe yaml — platforms, angles, variant_count, extra_constraints}

## Platform Profiles (V2) or Platforms (V1.1)
{all relevant platform yaml}

## Project Standards (auto-resolved)
{injected compact rules from skill registry, if any}

CONTEXT:
- Project: {project}
- Cycle: {cycle}
- Artifact store mode: hybrid
- Active recipe: {recipe_id or "none"}
- Active mode: {mode_id}
- Active platforms: {[platform_ids]}
```

---

## Phase-by-Phase Flow

### content-init (prerequisite)

**Reads**: Nothing (first run)
**Writes**: `content-init/{project}` (engram, config schema v2.0)
**What it collects**: repos, creator_core, content_modes, platform_profiles, content_recipes, defaults

---

### content-scan

**Reads**: `content-init/{project}` (repos, output_dir, defaults)
**Writes**: `content/{cycle}/scan` (engram) + `{output-dir}/{cycle}/scan.md` (file)
**What it does**: Runs git commands to gather commit history, branch activity, and PR data

**V2 impact**: None — scan is repo-agnostic; V2 config doesn't affect scanning.

---

### content-ideate

**Reads**:
- `content/{cycle}/scan` — raw activity log
- `content-init/{project}` — config (via orchestrator injection)
- Injected: creator_core / creator_profile, active_mode, active_recipe, platform_profiles

**Writes**: `content/{cycle}/ideas` (engram) + `{output-dir}/{cycle}/ideas.md` (file)

**V2 behavior**:
- Preferred angles from active recipe's `angles` list (if recipe is active)
- Falls back to mode's angle preferences, then to creator_core content_angles, then to built-in defaults
- `min_supporting_details` from recipe filters low-quality ideas

**Angle resolution**:
```
recipe.angles (if recipe active)
  └── OR: content_modes[mode].preferred_angles (if defined)
        └── OR: creator_core.content_angles (V1.1 fallback)
              └── OR: built-in default angle list from skill
```

---

### content-draft

**Reads**:
- `content/{cycle}/ideas` — idea cards
- `content-init/{project}` — config (via orchestrator injection)
- Injected: creator_core / creator_profile, active_mode, active_recipe, platform_profiles

**Writes**: `content/{cycle}/drafts` (engram) + `{output-dir}/{cycle}/idea-*.md` (files)

**V2 behavior**:
- `variant_strategies` from active mode (overrides creator_core defaults)
- `variant_count` from active recipe (overrides `drafts_per_idea` default)
- `extra_constraints` from active recipe injected as additional voice guardrails
- Platform formatting rules from `platform_profiles[active_platform]`
- Tone from `active_mode.tone_override` merged with `creator_core.voice`

**Mode application**:
```
creator_core.voice (base — never overridden)
  + active_mode.tone_override (merged/extended)
  + active_mode.opening_strategy (overrides default)
  + active_mode.variant_strategies (overrides creator_core.variant_strategies)
  + recipe.extra_constraints (additional guardrails)
```

---

### content-publish

**Reads**:
- `content/{cycle}/drafts` — draft summary + file paths
- `content-init/{project}` — config (via orchestrator injection)
- Injected: creator_core / creator_profile, platform_profiles

**Writes**: `content/{cycle}/published` (engram) + `{output-dir}/{cycle}/final/post-*.md` (files)

**V2 behavior**:
- Platform metadata from `platform_profiles[active_platform]`
- Final voice verification uses `creator_core.anti_patterns` + `creator_core.avoid_explicitly`
- `char_range` from platform profile for warnings

---

## Orchestrator: Recipe/Mode/Platform Resolution Algorithm

```python
# Called after startup questions, before first phase launch

def resolve_cycle_config(args, init_config):
    recipe = args.recipe
    mode = args.mode
    platform = args.platform

    # Step 1: Resolve recipe
    if recipe:
        recipe_config = init_config.content_recipes.get(recipe)
        if not recipe_config:
            warn("Recipe '{recipe}' not found. Using default mode.")
            recipe_config = None

    # Step 2: Resolve mode
    if mode:
        active_mode = init_config.content_modes.get(mode) or built_in_modes.get(mode)
    elif recipe_config and recipe_config.mode:
        active_mode = init_config.content_modes.get(recipe_config.mode)
    else:
        active_mode = init_config.content_modes.get("default") or built_in_modes["default"]

    # Step 3: Resolve platforms
    if platform:
        active_platforms = [platform]
    elif recipe_config and recipe_config.platforms:
        active_platforms = recipe_config.platforms
    else:
        active_platforms = ["linkedin"]  # default

    # Step 4: V1.1 fallback
    if not init_config.creator_core and init_config.creator_profile:
        creator_source = "v1.1-compat"
    else:
        creator_source = "v2"

    return {
        "active_recipe": recipe,
        "active_mode": active_mode,
        "active_platforms": active_platforms,
        "creator_source": creator_source
    }
```

---

## Engram Topic Keys

| Artifact | Topic Key | Produced By | Consumed By |
|----------|-----------|-------------|-------------|
| Project config | `content-init/{project}` | content-init | all phases |
| Cycle state | `content/{cycle}/state` | orchestrator | orchestrator (recovery) |
| Scan results | `content/{cycle}/scan` | content-scan | content-ideate |
| Ideas | `content/{cycle}/ideas` | content-ideate | content-draft |
| Drafts summary | `content/{cycle}/drafts` | content-draft | content-publish |
| Published log | `content/{cycle}/published` | content-publish | orchestrator |

---

## Creator Profile Forwarding (V2)

When launching any text-generating sub-agent (ideate, draft, publish), the orchestrator MUST forward:

1. The resolved creator config (V2 `creator_core` or V1.1 `creator_profile`)
2. The resolved mode config (full mode yaml)
3. The resolved recipe config (full recipe yaml, if active)
4. The resolved platform profiles (all relevant platforms)

This is NON-NEGOTIABLE. Without full context, output quality degrades.

### V1.1 Config Forwarding

If the loaded config is V1.1 (no `creator_core`), forward `creator_profile` in the V1.1 format. Sub-agents detect V1.1 automatically and apply Compatibility Fallbacks.

---

## Sub-Agent Prompt Templates (V2)

### content-ideate (V2 launch)
```
You are a content workflow executor for the ideate phase, not the orchestrator.
Do this phase's work yourself. Read your skill at
~/.config/opencode/skills/content-ideate/SKILL.md and follow it exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

## Creator Core
{full creator_core yaml}

## Active Mode
mode_id: {mode_id}
{full mode yaml}

## Active Recipe
recipe_id: {recipe_id or "none"}
{full recipe yaml, or "none"}

## Platform Profiles
{all active platform_profiles yaml}

## Project Standards (auto-resolved)
{compact rules from skill registry, if any}

CONTEXT:
- Project: {project}
- Cycle: {cycle}
- Active recipe: {recipe_id}
- Active mode: {mode_id}
- Active platforms: {platforms}
- Artifact store mode: hybrid

ARTIFACTS TO READ:
- Scan results: content/{cycle}/scan
- Init config: content-init/{project}

PERSIST:
- Engram: content/{cycle}/ideas
- File: {output-dir}/{cycle}/ideas.md
```

### content-draft (V2 launch)
```
You are a content workflow executor for the draft phase, not the orchestrator.
Do this phase's work yourself. Read your skill at
~/.config/opencode/skills/content-draft/SKILL.md and follow it exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

## Creator Core
{full creator_core yaml}

## Active Mode
mode_id: {mode_id}
{full mode yaml — opening_strategy, tone_override, variant_strategies, preferred_length}

## Active Recipe
recipe_id: {recipe_id or "none"}
{full recipe yaml — variant_count, extra_constraints; or "none"}

## Platform Profiles
{all active platform_profiles yaml}

## Project Standards (auto-resolved)
{compact rules from skill registry, if any}

CONTEXT:
- Project: {project}
- Cycle: {cycle}
- Active recipe: {recipe_id}
- Active mode: {mode_id}
- Active platforms: {platforms}
- Artifact store mode: hybrid

ARTIFACTS TO READ:
- Ideas: content/{cycle}/ideas
- Init config: content-init/{project}

PERSIST:
- Engram: content/{cycle}/drafts
- Files: {output-dir}/{cycle}/idea-{n}-{slug}.md
```

### content-publish (V2 launch)
```
You are a content workflow executor for the publish phase, not the orchestrator.
Do this phase's work yourself. Read your skill at
~/.config/opencode/skills/content-publish/SKILL.md and follow it exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

## Creator Core
{full creator_core yaml}

## Platform Profiles
{all active platform_profiles yaml}

## Project Standards (auto-resolved)
{compact rules from skill registry, if any}

CONTEXT:
- Project: {project}
- Cycle: {cycle}
- Active platforms: {platforms}
- Artifact store mode: hybrid
{if interactive mode with variant selections:}
- Variant selections: {Idea N → Variant X, ...}

ARTIFACTS TO READ:
- Drafts: content/{cycle}/drafts
- Init config: content-init/{project}

PERSIST:
- Engram: content/{cycle}/published
- Files: {output-dir}/{cycle}/final/post-{n}-{slug}.md
```

---

## Recovery After Session Loss

If context is lost (compaction, new session):

1. `mem_search("content/{cycle}/state", project)` → recover cycle state (includes active_recipe, active_mode, active_platforms)
2. `mem_search("content-init/{project}", project)` → recover full config
3. Reconstruct which phases completed from available artifacts
4. Resume from the next pending phase with recovered context
