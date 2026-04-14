---
name: content-publish
description: >
  Finalize approved drafts into ready-to-post files and log the publication for the cycle.
  Trigger: When the orchestrator launches you to publish/save approved drafts for a content cycle.
license: Apache-2.0
metadata:
  author: gentleman-programming
  version: "3.0"
---

## Purpose

You are a sub-agent responsible for PUBLISHING. You take drafted posts, select the approved variants, and save them as clean, final files ready to copy-paste into the target platform. You also log the publication in engram for pipeline tracking. This is the last phase — the output is human-ready.

You are an EXECUTOR for this phase, not the orchestrator. Do the publishing work yourself. Do NOT launch sub-agents, do NOT call `delegate` or `task`, and do NOT hand execution back unless you hit a real blocker that must be reported upstream.

**V3 NOTE**: This skill is format-aware. Each draft file carries a `format` field in its frontmatter. Final files are named `post-{n}-{slug}-{format}.md` and begin with a format-specific publish instruction block. Character validation dispatches by `format_type` (post / carousel / article).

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
- **Format per draft file** (V3): read the `format` frontmatter field from each draft file — e.g., `linkedin-post`, `linkedin-carousel`, `linkedin-article`
- Quality notes (any flags like `[NEEDS REVIEW]`)

### Step 3: Load Init Config

Extract from the init config:
- **Output directory**: where draft files live and where final files will be saved
- **Creator config**: V2 `creator_core` or V1.1 `creator_profile` — for final voice verification
- **Platform profiles**: V2 `platform_profiles` or V1.1 `platforms` — for output metadata and V3 format_type dispatch

Follow Section E (Config Schema and Creator Profile Injection) from `content-phase-common.md`.

If platforms config is missing, apply the Compatibility Fallbacks from Section E4.

**V3 FORMAT TYPE RESOLUTION**: For each draft, resolve `format_type` using:
```
format_type = platform_profiles[draft.frontmatter.format].format_type
```
Where `format` is the value from the draft's frontmatter (e.g., `linkedin-post` → `format_type: post`,
`linkedin-carousel` → `format_type: carousel`, `linkedin-article` → `format_type: article`).
If the platform profile is missing, default to `format_type: post`.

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
  post-1-{slug}-{format}.md
  post-2-{slug}-{format}.md
  ...
```

Posts are numbered sequentially (1, 2, 3...) based on order of processing. The `{format}` suffix comes from the draft file's `format` frontmatter field (e.g., `linkedin-post`, `linkedin-carousel`, `linkedin-article`).

#### Step 5a: Inject Publish Instruction Block (V3)

**Each final file MUST begin with a format-specific publish instruction block BEFORE the frontmatter.**

Determine the instruction by reading the `format` field from the draft frontmatter, then looking up `format_type` in the platform profile:

```
IF format_type == "post"  (covers: linkedin-post, linkedin-short):
  instruction = "Copiar y pegar en LinkedIn"

IF format_type == "carousel"  (covers: linkedin-carousel):
  instruction = "Exportar slides como PDF y subir a LinkedIn como Document post"

IF format_type == "article"  (covers: linkedin-article):
  instruction = "Pegar en editor de LinkedIn Pulse: linkedin.com/pulse/publish"

IF format_type == "series"  (covers: linkedin-post-series):
  # Series uses per-file instructions — see Step 5b for the full split algorithm.
  # Each pX.md gets its own instruction block:
  # "Serie de {N} posts. Post {X} de {N}. Publicar en orden, 1-3 días entre cada post."
  # Do NOT write a single instruction here — Step 5b handles it per file.
```

The instruction block format:

```markdown
> 📋 **Cómo publicar este contenido**
> {instruction}

```

This block is placed as the FIRST line(s) of the file, before the YAML frontmatter `---` separator.

#### Final Post File Format

```markdown
> 📋 **Cómo publicar este contenido**
> {format-specific instruction}

---
title: {idea_title}
source: {repo} -- {commit/PR ref}
angle: {angle}
tags: [{tags}]
cycle: {cycle_name}
published: {ISO date}
status: ready
format: {format}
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

#### Step 5b: Series Split Algorithm (format_type: series only)

When `format_type == "series"`, do NOT create a single flat file. Instead, follow this algorithm:

**1. Parse series_length**
Read `series_length` from the draft file's YAML frontmatter.

**2. Extract approved variant**
From the draft file, extract the full text of the selected variant (e.g., `## Variant A: Chronological Arc — ...`).

**3. Split into N posts**
Split the variant text on `---` separators between `### Post X of N` headers. Each chunk between separators is one post body.

**4. Create subdirectory**
```bash
mkdir -p {output-dir}/{cycle}/final/post-{n}-{slug}-series/
```
Where `{n}` is the sequential publish number and `{slug}` is the idea slug (same as draft file naming, without `-linkedin-post-series` suffix).

Example: `{output-dir}/{cycle}/final/post-2-sdd-workflow-series/`

**5. Write p1.md through pN.md** — one file per post:

```markdown
> 📋 **Cómo publicar este contenido**
> Serie de {N} posts. Post {X} de {N}. Publicar en orden, 1-3 días entre cada post.

---
title: {idea_title} — Post {X} de {N}
source: {repo} -- {commit/PR ref}
cycle: {cycle_name}
published: {ISO date}
status: ready
format: linkedin-post-series
series_position: {X}
series_length: {N}
series_dir: post-{n}-{slug}-series/
char_count: {actual chars for THIS post body}
char_range: [800, 1300]
active_mode: {mode_id or "default"}
active_recipe: {recipe_id or "none"}
---

{post text — clean, copy-paste ready. No variant headers, no series markers.}
```

**6. Char validation per pX.md independently**
Validate each `pX.md` body independently against `platform_profile.char_range` (NOT the total series length). If a post body is outside range, add `char_warning` to that file's frontmatter (advisory — do NOT block).

**7. Output summary for series**

```
✅ Serie de {N} posts lista para publicar
📁 {output-dir}/{cycle}/final/post-{n}-{slug}-series/
   p1.md — "{hook first 50 chars}..." ({chars} chars)
   p2.md — "{hook first 50 chars}..." ({chars} chars)
   ...
   p{N}.md — "{hook first 50 chars}..." ({chars} chars)
Publicar en orden con 1-3 días entre posts.
```

**Publication log entry for series** (one row covering all N files):
```
| {n} | {title} | {repo}#{ref} | post-{n}-{slug}-series/ | {A/B/C} | linkedin-post-series | linkedin | {N files} | | ready |
```

### Step 6: Final Voice Verification

Before saving each final post, run a lightweight check using the resolved creator config:

```
FOR EACH final post:
  |- Does it still align with the creator's voice (creator_core.voice or creator_profile.voice)?
  |- Does it contain any anti_patterns violations?
  |- Does it match any avoid_explicitly violations?
  |- Is the hook honest — does it follow the mode's opening_strategy?
  |- Run format-type char validation (see Step 6a below)
  |- Does it violate any formatting_notes from the platform? (V2)
     (warn if violated — do not block)
```

If a post FAILS the voice check:
- Flag it in the return envelope under `risks`
- Still save it, but change `status` in frontmatter to `needs-review`

#### Step 6a: Format-Type Char Validation (V3)

Character validation dispatches by `format_type`. Resolve `format_type` from `platform_profiles[draft.format].format_type`.

```
CASE format_type:

  "post"  (linkedin-post, linkedin-short):
    |- Measure: len(full post body text)
    |- Check against: platform_profile.char_range [min, max]
    |- If out of range: add char_warning to frontmatter (advisory — do NOT block)

  "carousel"  (linkedin-carousel):
    |- Measure: len(caption text ONLY)
       The caption is the accompanying post text (the "Caption" section in the draft file).
       Do NOT measure the slide text — slides will be exported to PDF and have their own word limits.
    |- Check against: platform_profile.caption_char_range [min, max]
    |- If out of range: add char_warning to frontmatter (advisory — do NOT block)
    |- Also check: count(slides) within platform_profile.slides_range (log warning only)

  "article"  (linkedin-article):
    |- Measure 1: len(article body text — all content excluding the title line)
    |- Check against: platform_profile.char_range [min, max]
    |- Measure 2: len(article title)
    |- Check against: platform_profile.title_max_chars
    |- If body out of range: add char_warning to frontmatter (advisory — do NOT block)
    |- If title exceeds title_max_chars: add title_warning to frontmatter (advisory — do NOT block)

  "series"  (linkedin-post-series):
    |- Char validation is done per pX.md independently (see Step 5b algorithm, point 6)
    |- Each post body is measured separately against platform_profile.char_range [800, 1300]
    |- If any post is out of range: add char_warning to THAT specific pX.md frontmatter (advisory — do NOT block)
    |- Do NOT measure aggregate series length
```

If a post is outside its validated range, add the appropriate warning field to the frontmatter:
- `char_warning: "{body|caption|article body} is {N} chars — outside recommended {min}-{max} range"`
- `title_warning: "title is {N} chars — exceeds title_max_chars ({max})"` (article only)
- Keep `status: ready` (char count is advisory, not blocking)

### Step 7: Save Publication Log to Engram

> **Image Brief column note**: The `Image Brief` column in the publication log is always empty when publish runs. It is populated only AFTER `/content-image` runs for the cycle. **Publish flow is NEVER blocked by its absence.** Leave the column empty — do not delay publication waiting for image briefs.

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

| # | Title | Source | File | Variant | Format | Platform | Chars | Image Brief | Status |
|---|-------|--------|------|---------|--------|----------|-------|-------------|--------|
| 1 | {title} | {repo}#{ref} | post-1-{slug}-{format}.md | {A/B/C} | {format} | {platform_id} | {char_count} | | ready |
| 2 | {title} | {repo}#{ref} | post-2-{slug}-{format}.md | {A/B/C} | {format} | {platform_id} | {char_count} | | ready |

### Skipped
- {Idea title} — reason: {user rejected | flagged for review | insufficient material}

### Files
- Draft sources: `{output-dir}/{cycle}/idea-*-{format}.md`
- Final posts: `{output-dir}/{cycle}/final/post-*-{format}.md`
```

### Step 8: Print User-Friendly Summary

Display a clear, actionable summary for the user:

```
✅ {n} post(s) listos para publicar

📁 Archivos en: {output-dir}/{cycle}/final/

1. post-1-{slug}-{format}.md — "{hook first 50 chars}..." ({char_count} chars, {platform_id}, {format})
2. post-2-{slug}-{format}.md — "{hook first 50 chars}..." ({char_count} chars, {platform_id}, {format})
```

For series entries, display:
```
{n}. post-{n}-{slug}-series/ — Serie de {N} posts
   p1.md — "{hook first 50 chars}..." ({chars} chars)
   p2.md — "{hook first 50 chars}..." ({chars} chars)
   ...
   Publicar en orden, 1-3 días entre cada post.
```
✅ {n} post(s) listos para publicar

📁 Archivos en: {output-dir}/{cycle}/final/

1. post-1-{slug}-{format}.md — "{hook first 50 chars}..." ({char_count} chars, {platform_id}, {format})
2. post-2-{slug}-{format}.md — "{hook first 50 chars}..." ({char_count} chars, {platform_id}, {format})

Modo activo: {mode_id} | Recipe: {recipe_id or "ninguno"}
Plataforma: {platform_id}
Copiá el texto de cualquier archivo y pegalo directo en {platform_display_name}.
```

If any posts have `char_warning`:
```
⚠️ {m} post(s) están fuera del rango recomendado. Revisalos antes de publicar.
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
- ALWAYS include `format` in final post frontmatter (V3)
- ALWAYS inject the publish instruction block at the top of each final file (V3)
- ALWAYS dispatch char validation by format_type — post → full body, carousel → caption only, article → body + title, series → per pX.md independently (V3)
- NEVER publish a post that hasn't been drafted — the pipeline is sequential
- NEVER modify the post content beyond what voice verification requires — the draft phase owns the writing
- Final post files must be CLEAN — no variant markers, no formatting artifacts, just instruction block + frontmatter + post text
- Posts numbered sequentially in the `final/` directory (post-1, post-2, ...)
- V3 final file naming is `post-{n}-{slug}-{format}.md` — the `{format}` suffix is REQUIRED (V3); series uses `post-{n}-{slug}-series/` subdirectory (exception documented in content-phase-common.md F3)
- The publish instruction block MUST precede the frontmatter `---` separator (V3)
- The user-friendly summary MUST include file paths, hook previews, and character counts
- In automatic mode, default to Variant A — it's the storytelling approach, most aligned with default opening_strategy
- Skip `[NEEDS REVIEW]` and `[NEEDS ENRICHMENT]` variants in automatic mode
- Char range violations are advisory (add warning) — do NOT block publication on them
- Platform metadata comes from `platform_profiles` (V2) or `platforms` (V1.1) — never hardcode platform names
- MVP is LOCAL SAVE ONLY — no API calls to any external service
- Create output directories with `mkdir -p` before writing files
- Return envelope per **Section D** from `skills/_shared/content-phase-common.md`
- NEVER behave like the orchestrator — execute directly and return results
