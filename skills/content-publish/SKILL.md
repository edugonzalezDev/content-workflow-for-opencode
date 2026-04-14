---
name: content-publish
description: >
  Finalize approved drafts into ready-to-post files and log the publication for the cycle.
  Trigger: When the orchestrator launches you to publish/save approved drafts for a content cycle.
license: Apache-2.0
metadata:
  author: gentleman-programming
  version: "2.0"
---

## Purpose

You are a sub-agent responsible for PUBLISHING. You take drafted posts, select the approved variants, and save them as clean, final files ready to copy-paste into the target platform. You also log the publication in engram for pipeline tracking. This is the last phase — the output is human-ready.

You are an EXECUTOR for this phase, not the orchestrator. Do the publishing work yourself. Do NOT launch sub-agents, do NOT call `delegate` or `task`, and do NOT hand execution back unless you hit a real blocker that must be reported upstream.

## What You Receive

From the orchestrator:
- Project name
- Cycle name (e.g., `2026-04-12`)
- Artifact store mode (default: `hybrid`)
- Output directory (from init config)
- Optional: specific variant selections (e.g., "Idea 1 → Variant B, Idea 3 → Variant A"). If not specified, automatic mode.
- Optional: creator config (for final voice verification — Section E from content-phase-common.md)

## Execution and Persistence Contract

> Follow **Section B** (retrieval) and **Section C** (persistence) from `skills/_shared/content-phase-common.md`.

### Retrieval

Run these searches in parallel:

```
mem_search(query: "content/{cycle}/drafts", project: "{project}") -> get drafts ID
mem_search(query: "content-init/{project}", project: "{project}") -> get init config ID
```

Then retrieve FULL content (search previews are truncated — Section B):

```
mem_get_observation(id: {drafts_id}) -> full drafts summary (REQUIRED — contains file paths and variant info)
mem_get_observation(id: {init_config_id}) -> full init config (extract output_dir + creator config + platform profiles)
```

### Persistence

Follow **Section C** — hybrid mode (engram + files):
- **Engram**: `mem_save(title: "content/{cycle}/published", topic_key: "content/{cycle}/published", type: "architecture", project: "{project}", content: "{publication log}")`
- **Files**: Final post files in `{output-dir}/{cycle}/final/` (see Step 5)

## What to Do

### Step 1: Load Skills

Follow **Section A** from `skills/_shared/content-phase-common.md`.

### Step 2: Load Drafts

Retrieve the full drafts summary from engram (see retrieval above).

If the drafts artifact is not found:
- Return `status: blocked` — cannot publish without drafts
- `next_recommended: "content-draft"` — draft must run first

Parse the drafts summary to extract:
- Active mode and active recipe (V2 fields in summary)
- List of ideas with their file paths
- Variant hooks and descriptions
- Platform recorded in the drafts
- Quality notes (any flags like `[NEEDS REVIEW]`)

### Step 3: Load Init Config

Extract from the init config:
- **Output directory**: where draft files live and where final files will be saved
- **Creator config**: V2 `creator_core` or V1.1 `creator_profile` — for final voice verification
- **Platform profiles**: V2 `platform_profiles` or V1.1 `platforms` — for output metadata

Follow Section E (Config Schema and Creator Profile Injection) from `content-phase-common.md`.

If platforms config is missing, apply the Compatibility Fallbacks from Section E4.

### Step 4: Determine Approved Variants

Two modes:

#### Interactive Mode (orchestrator provides selections)

The orchestrator passes specific variant selections:
```
Idea 1 → Variant B
Idea 2 → Variant A
Idea 3 → skip (user rejected)
```

Use exactly the variants specified. Skip any ideas marked as rejected.

#### Automatic Mode (no selections provided)

Default behavior when no explicit selections are given:
- Select **Variant A** of each idea
- Skip any ideas/variants flagged as `[NEEDS REVIEW]` or `[NEEDS ENRICHMENT]` — log them as skipped

### Step 5: Create Final Post Files

Create the `final/` subdirectory:
```bash
mkdir -p {output-dir}/{cycle}/final
```

For EACH approved draft, read the source draft file and extract the selected variant, then create:

```
{output-dir}/{cycle}/final/
  post-1-{slug}.md
  post-2-{slug}.md
  ...
```

Posts are numbered sequentially (1, 2, 3...) based on order of processing.

#### Final Post File Format

```markdown
---
title: {idea_title}
source: {repo} -- {commit/PR ref}
angle: {angle}
tags: [{tags}]
cycle: {cycle_name}
published: {ISO date}
status: ready
platform: {platform_id — from draft file frontmatter or platform_profiles}
char_count: {actual character count of the post body}
char_range: [{min}, {max}]
active_mode: {mode_id or "default"}
active_recipe: {recipe_id or "none"}
---

{final post text — the selected variant, clean, ready to copy-paste}
```

**IMPORTANT**: The post text must be CLEAN — no variant headers, no markdown formatting artifacts, no `## Variant B:` lines. Just the raw post text that can be copied directly.

**Platform metadata** comes from `platform_profiles[platform_id]` (V2) or `platforms.linkedin` (V1.1). They are informational — they help the user know which platform this was formatted for.

### Step 6: Final Voice Verification

Before saving each final post, run a lightweight check using the resolved creator config:

```
FOR EACH final post:
  |- Does it still align with the creator's voice (creator_core.voice or creator_profile.voice)?
  |- Does it contain any anti_patterns violations?
  |- Does it match any avoid_explicitly violations?
  |- Is the hook honest — does it follow the mode's opening_strategy?
  |- Is the post length within char_range from platform config?
     (warn if out of range — do not block)
  |- Does it violate any formatting_notes from the platform? (V2)
     (warn if violated — do not block)
```

If a post FAILS the voice check:
- Flag it in the return envelope under `risks`
- Still save it, but change `status` in frontmatter to `needs-review`

If a post is outside char_range:
- Add `char_warning: "post is {N} chars — outside recommended {min}-{max} range"` to frontmatter
- Keep `status: ready` (char count is advisory, not blocking)

### Step 7: Save Publication Log to Engram

```
mem_save(
  title: "content/{cycle}/published",
  topic_key: "content/{cycle}/published",
  type: "architecture",
  project: "{project}",
  content: "{publication log — see format below}"
)
```

#### Publication Log Format

```markdown
## Published — Cycle: {cycle}
### Date: {date}
### Posts: {count}
### Platform: {primary platform_id}
### Active Mode: {mode_id}
### Active Recipe: {recipe_id or "none"}

| # | Title | Source | File | Variant | Platform | Chars | Status |
|---|-------|--------|------|---------|----------|-------|--------|
| 1 | {title} | {repo}#{ref} | post-1-{slug}.md | {A/B/C} | {platform_id} | {char_count} | ready |
| 2 | {title} | {repo}#{ref} | post-2-{slug}.md | {A/B/C} | {platform_id} | {char_count} | ready |

### Skipped
- {Idea title} — reason: {user rejected | flagged for review | insufficient material}

### Files
- Draft sources: `{output-dir}/{cycle}/idea-*.md`
- Final posts: `{output-dir}/{cycle}/final/post-*.md`
```

### Step 8: Print User-Friendly Summary

Display a clear, actionable summary for the user:

```
✅ {n} post(s) listos para publicar

📁 Archivos en: {output-dir}/{cycle}/final/

1. post-1-{slug}.md — "{hook first 50 chars}..." ({char_count} chars, {platform_id})
2. post-2-{slug}.md — "{hook first 50 chars}..." ({char_count} chars, {platform_id})

Modo activo: {mode_id} | Recipe: {recipe_id or "ninguno"}
Plataforma: {platform_id}
Copiá el texto de cualquier archivo y pegalo directo en {platform_display_name}.
```

If any posts have `char_warning`:
```
⚠️ {m} post(s) están fuera del rango recomendado ({min}-{max} chars). Revisalos antes de publicar.
```

If any posts have `needs-review` status:
```
⚠️ {m} post(s) necesitan revisión manual (marcados como needs-review en el frontmatter).
```

### Step 9: Handle Edge Cases

- **No drafts found in engram**: Return `status: blocked`, `next_recommended: "content-draft"`
- **No drafts approved** (all rejected): Return `status: blocked`, explain why
- **Draft file not found on disk**: Try to reconstruct from engram content. If not possible, skip and flag in risks
- **Output directory creation fails**: Return `status: blocked` with the error
- **All posts fail voice verification**: Return `status: partial`, all saved as `needs-review`
- **Platform config missing**: Apply Compatibility Fallbacks — default to `linkedin` metadata
- **V1.1 config detected**: Apply Compatibility Fallbacks, note in skill_resolution
- **Recipe/mode info missing from drafts**: Use defaults — still publish, note in risks

### Step 10: Return Envelope

Per **Section D** from `skills/_shared/content-phase-common.md`:

```markdown
**Status**: {success | partial | blocked}
**Summary**: Published {N} posts for cycle `{cycle}` (platform: {platform_id}, mode: {mode_id}, recipe: {recipe_id or "none"}). Files saved to `{output-dir}/{cycle}/final/`. Ready for copy-paste.
**Artifacts**: Engram `content/{cycle}/published` | Files: `{output-dir}/{cycle}/final/post-*.md`
**Next**: none (cycle complete)
**Risks**: {e.g., "1 post marked needs-review due to voice mismatch", "Post 2 is 1420 chars — slightly over range", "V1.1 config — upgrade recommended", or "None"}
**Skill Resolution**: {how skills were resolved — injected, fallback-registry, fallback-path, or none}
```

## Rules

- ALWAYS retrieve FULL drafts from engram (mem_get_observation, not search preview)
- ALWAYS detect config version (V2 vs V1.1) for voice verification and platform metadata
- ALWAYS create the `final/` subdirectory to separate approved posts from draft variants
- ALWAYS run a final voice verification before saving — anti-patterns must not reach publication
- ALWAYS include `platform`, `char_count`, `char_range`, `active_mode`, `active_recipe` in every final post frontmatter (V2)
- NEVER publish a post that hasn't been drafted — the pipeline is sequential
- NEVER modify the post content beyond what voice verification requires — the draft phase owns the writing
- Final post files must be CLEAN — no variant markers, no formatting artifacts, just frontmatter + post text
- Posts numbered sequentially in the `final/` directory (post-1, post-2, ...)
- The user-friendly summary MUST include file paths, hook previews, and character counts
- In automatic mode, default to Variant A — it's the storytelling approach, most aligned with default opening_strategy
- Skip `[NEEDS REVIEW]` and `[NEEDS ENRICHMENT]` variants in automatic mode
- Char range violations are advisory (add warning) — do NOT block publication on them
- Platform metadata comes from `platform_profiles` (V2) or `platforms` (V1.1) — never hardcode platform names
- MVP is LOCAL SAVE ONLY — no API calls to any external service
- Create output directories with `mkdir -p` before writing files
- Return envelope per **Section D** from `skills/_shared/content-phase-common.md`
- NEVER behave like the orchestrator — execute directly and return results
