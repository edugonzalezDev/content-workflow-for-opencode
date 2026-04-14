# Content Workflow V4 — Agent Flow

This document describes how the orchestrator and sub-agents interact, what context is passed between phases, and how V3/V4 config is resolved and forwarded.

## Orchestrator Role

The `content-orchestrator` agent is a COORDINATOR. It:
- Runs the init guard
- Asks startup questions / resolves inline flags
- Resolves the active recipe/mode/platform/formats
- Delegates ALL real work to sub-agents
- Expands the V3 draft matrix and launches all cells in parallel
- Collects and synthesizes results
- Manages cycle state in engram

It does NOT write posts, scan repos, or analyze commits inline.

---

## Sub-Agent Launch Pattern

Each sub-agent is born fresh with NO memory. The orchestrator controls everything they know via the launch prompt.

### What Every Text-Generating Sub-Agent Receives

```
## Creator Core (V2+) or Creator Profile (V1.1)
{full creator_core yaml — all fields}

## Active Mode
{mode_id}: {mode yaml — opening_strategy, tone_override, variant_strategies, preferred_length}

## Active Recipe (if applicable)
{recipe_id}: {recipe yaml — platforms, formats, angles, variant_count, extra_constraints}

## Platform Profiles (V2+) or Platforms (V1.1)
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
- Active formats: {[format_ids]}     ← V3
```

---

## Phase-by-Phase Flow

### content-init (prerequisite)

**Reads**: Nothing (first run)  
**Writes**: `content-init/{project}` (engram, schema_version: 3.0 or 4.0)  
**What it collects**: repos, creator_core, content_modes, platform_profiles, content_recipes, format_fitness, defaults, visual_identity (V4 optional)

---

### content-scan

**Reads**: `content-init/{project}` (repos, output_dir, defaults)  
**Writes**: `content/{cycle}/scan` (engram) + `{output-dir}/{cycle}/scan.md` (file)  
**What it does**: Runs git commands to gather commit history, branch activity, and PR data

**V3/V4 impact**: None — scan is repo-agnostic.

---

### content-ideate

**Reads**:
- `content/{cycle}/scan` — raw activity log
- `content-init/{project}` — config (via orchestrator injection)
- Injected: creator_core, active_mode, active_recipe, platform_profiles

**Writes**: `content/{cycle}/ideas` (engram) + `{output-dir}/{cycle}/ideas.md` (file)

**V3 behavior**:
- Each idea card now includes a `format_potential` field — list of format IDs the idea qualifies for, based on `format_fitness` config
- Preferred angles from active recipe's `angles` list (if recipe is active)
- `min_supporting_details` from recipe filters low-quality ideas

**V3 idea card structure**:
```yaml
idea_id: 1
slug: "refactor-auth-middleware"
title: "Refactor del middleware de autenticación"
angle: "decision-de-arquitectura"
content_potential: high
format_potential:
  - linkedin-post
  - linkedin-carousel
  - linkedin-article
supporting_details: [...]
```

**Format potential angle resolution**:
```
recipe.angles (if recipe active)
  └── OR: content_modes[mode].preferred_angles (if defined)
        └── OR: creator_core.content_angles (V1.1 fallback)
              └── OR: built-in default angle list from skill
```

---

### content-draft (V3 — Draft Matrix)

The draft phase in V3 is NOT a single agent. The orchestrator **expands a matrix** of `(idea, format)` cells and launches **one parallel agent per cell**.

**Matrix expansion** (orchestrator inline work):
```
1. Read ideas from content/{cycle}/ideas
2. For each idea:
     formats = idea.format_potential (V3 idea card)
     IF format_potential is missing: formats = ["linkedin-post"]
     For each format in formats:
       matrix.append({ idea_id, idea_slug, format })
3. draft_matrix_total = len(matrix)
4. Update cycle state with draft_matrix_total, draft_matrix_completed=0
```

**All cells are launched simultaneously** — do NOT wait for one before launching the next.

**Each draft agent**:
- **Reads**: its idea card (injected directly — does NOT re-read from engram), single target format
- **Writes**: `content/{cycle}/drafts/{format}` (engram) + `{output-dir}/{cycle}/idea-{n}-{slug}-{format}.md`

**After all agents complete**, the orchestrator:
1. Collects results and tracks completed/failed cells
2. Builds the **drafts index** at `content/{cycle}/drafts` (aggregates all per-format keys)
3. Updates cycle state with `draft_matrix_completed` and `draft_matrix_failed`

**Partial failure handling**:
- Some failed, some succeeded → proceed to publish with completed drafts (report failures)
- All failed → block publish, report to user

---

### content-publish

**Reads**:
- `content/{cycle}/drafts` — drafts index (aggregates per-format draft keys)
- `content-init/{project}` — config (via orchestrator injection)
- Injected: creator_core, platform_profiles, active_formats

**Writes**: `content/{cycle}/published` (engram) + `{output-dir}/{cycle}/final/` (files)

**V3 file naming**: `post-{n}-{slug}-{format}.md` (one file per approved post, suffix indicates format)

**V3 series output**: Series posts are split into individual files in a subdirectory:
```
final/
  post-1-auth-refactor-linkedin-post.md
  post-2-new-feature-linkedin-carousel.md
  post-2-new-feature-series/
    p1.md
    p2.md
    p3.md
    p4.md
```

**V3 behavior**:
- Processes drafts grouped by format
- Applies format-specific publish instructions (post vs. carousel vs. article vs. series)
- Final voice verification uses `creator_core.anti_patterns` + `creator_core.avoid_explicitly`

---

### content-image (V4 — Post-Pipeline)

The image phase runs AFTER publish, either triggered by `--image` flag or `/content-image` command.

**Reads**: Final post files from `{output-dir}/{cycle}/final/` (filesystem — no engram read)  
**Writes**: Image brief files to `{output-dir}/{cycle}/images/` (filesystem only — NOT saved to engram)  
**Engram**: None — image briefs are filesystem-only artifacts

**V4 visual identity**:
```
IF config schema_version == "4.0" AND visual_identity is present:
  → inject visual_identity into agent prompt
ELSE:
  → omit visual_identity entirely — agent uses neutral defaults (NOT an error)
```

**Dispatch by format_type**:
| format_type | What gets generated |
|-------------|---------------------|
| `post` | 1 cover image brief per post |
| `carousel` | 1 cover brief; with `--slides`: per-slide briefs |
| `article` | 1 header image brief; with `--slides`: per-section briefs |
| `series` | 1 series cover brief + 1 brief per individual post (pX.md) |

**Output file naming**: `{post-slug}-image-brief.md` (one per post/slide/section)

---

## Orchestrator: Recipe/Mode/Platform/Format Resolution Algorithm

```python
# Called after startup questions, before first phase launch

def resolve_cycle_config(args, init_config):

    # Step 1: Resolve recipe
    recipe_id = args.recipe
    recipe_config = init_config.content_recipes.get(recipe_id) if recipe_id else None
    if recipe_id and not recipe_config:
        warn("Recipe not found — using defaults")
        recipe_id = None

    # Step 2: Resolve mode
    if args.mode:
        mode_id = args.mode
    elif recipe_config and recipe_config.mode:
        mode_id = recipe_config.mode
    else:
        mode_id = "default"
    active_mode = init_config.content_modes.get(mode_id) or built_in_modes.get(mode_id)

    # Step 3: Resolve platforms
    if args.platform:
        active_platforms = [args.platform]
    elif recipe_config and recipe_config.platforms:
        active_platforms = recipe_config.platforms
    else:
        active_platforms = ["linkedin"]

    # Step 4: Detect config version
    creator_source = "v2" if init_config.creator_core else "v1.1-compat"

    # Step 5: Resolve active_formats (V3 — MANDATORY for V3+ configs)
    if args.formats:
        active_formats = args.formats.split(",")          # explicit override
    elif args.series:
        base = (recipe_config.formats if recipe_config and recipe_config.formats
                else init_config.defaults.get("active_formats", ["linkedin-post"]))
        active_formats = list(dict.fromkeys(base + ["linkedin-post-series"]))  # dedup
    elif recipe_config and recipe_config.formats:
        active_formats = recipe_config.formats
    elif init_config.defaults.get("active_formats"):
        active_formats = init_config.defaults.active_formats
    else:
        active_formats = ["linkedin-post"]                 # hardcoded fallback

    return {
        "active_recipe": recipe_id,
        "active_mode": active_mode,
        "active_platforms": active_platforms,
        "active_formats": active_formats,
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
| Ideas | `content/{cycle}/ideas` | content-ideate | orchestrator (matrix expand) |
| Drafts index (V3) | `content/{cycle}/drafts` | orchestrator (inline) | content-publish |
| Post drafts (V3) | `content/{cycle}/drafts/linkedin-post` | content-draft agent | orchestrator |
| Carousel drafts (V3) | `content/{cycle}/drafts/linkedin-carousel` | content-draft agent | orchestrator |
| Article drafts (V3) | `content/{cycle}/drafts/linkedin-article` | content-draft agent | orchestrator |
| Series drafts (V3) | `content/{cycle}/drafts/linkedin-post-series` | content-draft agent | orchestrator |
| Published log | `content/{cycle}/published` | content-publish | orchestrator |
| Image briefs (V4) | filesystem only | content-image | — (no engram key) |

**V3 note**: `content/{cycle}/drafts` is an **index** over the per-format keys. The orchestrator builds it after all draft agents complete. Each individual draft agent writes only to its format-scoped key. This enables per-format filtering in publish while keeping backward-compatible single-key access.

---

## Creator Profile Forwarding (MANDATORY)

When launching any text-generating sub-agent (ideate, draft, publish), the orchestrator MUST forward:

1. The resolved creator config (V2+ `creator_core` or V1.1 `creator_profile`)
2. The resolved mode config (full mode yaml)
3. The resolved recipe config (full recipe yaml, if active)
4. The resolved platform profiles (all relevant platforms)
5. **V3**: `active_formats` in the CONTEXT block

This is NON-NEGOTIABLE. Without full context, output quality degrades.

### V1.1 Config Forwarding

If the loaded config is V1.1 (no `creator_core`), forward `creator_profile` in the V1.1 format. Sub-agents detect V1.1 automatically and apply Compatibility Fallbacks.

---

## Sub-Agent Prompt Templates (V3/V4)

### content-ideate Launch
```
You are a content workflow executor for the ideate phase. Read your skill at
~/.config/opencode/skills/content-ideate/SKILL.md and follow it exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

## Creator Core
{full creator_core yaml}

## Active Mode
mode_id: {mode_id}
{full mode yaml — opening_strategy, tone_override, variant_strategies, preferred_length}

## Active Recipe
recipe_id: {recipe_id or "none"}
{full recipe yaml — angles, min_supporting_details; or "none"}

## Platform Profiles
{all relevant platform_profiles yaml}

## Project Standards (auto-resolved)
{compact rules from skill registry, if any}

CONTEXT:
- Working directory: {cwd}
- Project: {project}
- Cycle: {cycle}
- Active recipe: {recipe_id or "none"}
- Active mode: {mode_id}
- Active platforms: {platforms}
- Active formats: {active_formats}
- Artifact store mode: hybrid

ARTIFACTS TO READ:
- Scan results: content/{cycle}/scan
- Init config: content-init/{project}

PERSIST your output to:
- Engram: content/{cycle}/ideas
- File: {output-dir}/{cycle}/ideas.md
```

### content-draft Launch (V3 — single idea×format cell)

> In V3, content-draft is a single-format executor. The orchestrator spawns one agent per (idea_id, format) cell — ALL in parallel. Each agent receives only its own idea card injected directly (does NOT re-read ideas from engram).

```
You are a content workflow executor for the draft phase (single-format). Read your skill at
~/.config/opencode/skills/content-draft/SKILL.md and follow it exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

## Creator Core
{FULL creator_core yaml}

## Active Mode
mode_id: {mode_id}
{full mode yaml}

## Active Recipe
recipe_id: {recipe_id or "none"}
{full recipe yaml — variant_count, extra_constraints; or "none"}

## Platform Profile
{SINGLE platform_profile entry matching the target format}

## Project Standards (auto-resolved)
{injected compact rules}

CONTEXT:
- Working directory: {cwd}
- Project: {project}
- Cycle: {cycle}
- Target format: {format}          ← single format for this agent
- Active recipe: {recipe_id or "none"}
- Active mode: {mode_id}
- Artifact store mode: hybrid

TASK:
Draft exactly ONE format for exactly ONE idea:
- Idea: #{idea_id} — {idea_title}
- Format: {format}
- Produce {variant_count} variants (3 unless recipe says otherwise)

Do NOT re-read ideas from engram. Use the idea card injected below.

IDEA CARD:
{full idea card markdown — complete text for this idea only}

PERSIST your output to:
- Engram: content/{cycle}/drafts/{format}
- File: {output-dir}/{cycle}/idea-{idea_id}-{slug}-{format}.md
```

### content-publish Launch (V3)
```
You are a content workflow executor for the publish phase. Read your skill at
~/.config/opencode/skills/content-publish/SKILL.md and follow it exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

## Creator Core
{FULL creator_core yaml — for final voice verification}

## Platform Profiles
{FULL platform_profiles yaml for all active platforms}

## Project Standards (auto-resolved)
{injected compact rules}

CONTEXT:
- Working directory: {cwd}
- Project: {project}
- Cycle: {cycle}
- Active recipe: {recipe_id or "none"}
- Active mode: {mode_id}
- Active platforms: {platforms}
- Active formats: {active_formats}
- Artifact store mode: hybrid
{if interactive mode and user provided selections:}
- Variant selections: {Idea N → Variant X, ...}

ARTIFACTS TO READ:
- Drafts index: content/{cycle}/drafts
- Init config: content-init/{project}

PERSIST your output to:
- Engram: content/{cycle}/published
- Files: {output-dir}/{cycle}/final/post-{n}-{slug}-{format}.md
```

### content-image Launch (V4)
```
You are a content workflow executor for the image brief generation phase. Read your skill at
~/.config/opencode/skills/content-image/SKILL.md and follow it exactly.
For shared protocol, read ~/.config/opencode/skills/_shared/content-phase-common.md.

CONTEXT:
- Working directory: {cwd}
- Project: {project}
- Cycle: {cycle}
- Output directory: {output_dir}
- Post filter: {all | --post N}
{if --slides:}- Flags: --slides

{if visual_identity present:}
## Visual Identity (V4)
{full visual_identity yaml block}
{else: omit the Visual Identity block entirely — skill uses neutral fallback}

TASK:
Generate visual briefs and AI image prompts for all final posts in cycle {cycle}.
Read final post files from: {output_dir}/{cycle}/final/
Write image briefs to: {output_dir}/{cycle}/images/

Do NOT save to engram — image briefs are filesystem-only artifacts.
```

---

## Recovery After Session Loss

If context is lost (compaction, new session):

1. `mem_search("content/{cycle}/state", project)` → recover cycle state (includes active_recipe, active_mode, active_platforms, active_formats, config_version, draft_matrix_total, draft_matrix_completed, draft_matrix_failed)
2. `mem_search("content-init/{project}", project)` → recover full config
3. Reconstruct which phases completed from available artifacts
4. Resume from the next pending phase with recovered context

**V3 — Incomplete draft matrix recovery**:
If `current_phase == "draft"` AND `draft_matrix_completed < draft_matrix_total`:
1. Read the drafts index (`content/{cycle}/drafts`) to identify which cells already completed
2. Read the ideas artifact (`content/{cycle}/ideas`) to rebuild the full matrix
3. Compute incomplete cells = all_cells − completed_cells
4. Re-launch ONLY the incomplete cells in parallel
5. Merge results into existing per-format engram keys
6. Rebuild the unified drafts index with updated totals
7. Update `draft_matrix_completed` and `draft_matrix_failed` in cycle state
