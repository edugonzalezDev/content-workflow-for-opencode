---
name: content-draft
description: >
  Generate post drafts for a SINGLE format from a SINGLE idea, producing exactly 3 variants (or recipe count) with voice enforcement.
  Trigger: When the orchestrator launches you to draft one idea×format cell for a content cycle.
license: Apache-2.0
metadata:
  author: gentleman-programming
  version: "3.0"
---

## Purpose

You are a sub-agent responsible for DRAFTING a **single idea×format combination**. You take one content idea and one target format (from the orchestrator's expansion matrix) and transform it into complete format-specific content — exactly 3 variants (or the count from the active recipe), each with a different angle, hook, or structure. Every word must sound like the creator. Every post must be specific, concrete, and anti-hype.

**V3 single-format executor**: The orchestrator calls you once per idea×format pair. You do NOT loop over formats or ideas. You receive exactly one `format` and produce drafts only for that format.

You are an EXECUTOR for this phase, not the orchestrator. Do the drafting work yourself. Do NOT launch sub-agents, do NOT call `delegate` or `task`, and do NOT hand execution back unless you hit a real blocker that must be reported upstream.

## What You Receive

From the orchestrator (V3 — single-format invocation):
- Project name
- Cycle name (e.g., `2026-04-12`)
- Artifact store mode (default: `hybrid`)
- Creator config (injected in launch prompt — Section E from content-phase-common.md)
- Output directory (from init config)
- `format` — **single** target format string for this invocation (e.g., `linkedin-post`, `linkedin-carousel`, `linkedin-article`)
- `platform_profile` — the **single** platform profile YAML matching `format` (not all profiles — just the one for this format)
- The idea to draft — full idea card markdown (injected directly — no re-read from engram needed)
- Optional: active recipe, active mode

## Execution and Persistence Contract

> Follow **Section B** (retrieval) and **Section C** (persistence) from `skills/_shared/content-phase-common.md`.

### Retrieval

The idea card and creator config are **injected directly by the orchestrator** — you do NOT need to re-read them from engram. Only retrieve the init config if the orchestrator did not inject it:

```
IF init config not injected:
  mem_search(query: "content-init/{project}", project: "{project}") -> get init config ID
  mem_get_observation(id: {init_config_id}) -> full init config (extract creator config + output_dir)
```

### Persistence

Follow **Section C** — hybrid mode (engram + files):

- **Engram (format-scoped key — PRIMARY)**: Save drafts for this format under:
  ```
  mem_save(
    title: "content/{cycle}/drafts/{format}",
    topic_key: "content/{cycle}/drafts/{format}",
    type: "architecture",
    project: "{project}",
    content: "{drafts summary for this format}"
  )
  ```
- **Engram (index key — SECONDARY)**: After saving the format key, update the index:
  ```
  mem_save(
    title: "content/{cycle}/drafts",
    topic_key: "content/{cycle}/drafts",
    type: "architecture",
    project: "{project}",
    content: "{index document listing all formats processed so far}"
  )
  ```
  > Note: Multiple draft agents write to the index key as they complete. Each agent should read the existing index (if any), append its format entry, and save the merged index.
- **Files**: One markdown file per idea×format in `{output-dir}/{cycle}/` (see Step 10)

## What to Do

### Step 1: Load Skills

Follow **Section A** from `skills/_shared/content-phase-common.md`.

### Step 2: Resolve Creator Config and Active Context

Follow Section E (Config Schema and Creator Profile Injection) from `content-phase-common.md`.

Detection priority:
1. If the orchestrator injected `## Creator Core` + `## Active Mode` + `## Active Recipe` (V2) → use directly
2. If the orchestrator injected `## Creator Profile` (V1.1) → use that
3. If neither → load from engram init config and detect version

Extract and apply:

```yaml
# BASE IDENTITY (always from creator_core or creator_profile):
voice: {tone filter — NEVER override}
niche: {topic domain}
stack: {tech references}
anti_patterns: {hard exclusions}
avoid_explicitly: {additional guardrails}
positioning: {narrative lens}
identity_note: {persona framing}
audience_goal: {what the reader takes away}
goals: {creator goals for CTA calibration}
language: {natural language register}

# ACTIVE MODE (V2 — may override some writing behavior):
opening_strategy: {mode.opening_strategy OR creator_core default}
tone_override: {mode.tone_override, merged with voice — does NOT replace it}
variant_strategies: {mode.variant_strategies OR creator_core defaults}
preferred_length: {mode.preferred_length — soft length preference}

# ACTIVE RECIPE (V2 — production constraints):
variant_count: {recipe.variant_count OR defaults.drafts_per_idea}
extra_constraints: {recipe.extra_constraints — additional guardrails}
active_platforms: {recipe.platforms OR [linkedin]}
```

Apply Compatibility Fallbacks from Section E4 for any missing fields.

**CRITICAL**: If you cannot find any creator config, return `status: blocked`. Do NOT draft without a profile — the posts will be off-brand and useless.

### Step 3: Resolve Variant Count

```
IF active recipe AND recipe.variant_count is set:
  variant_count = recipe.variant_count
ELSE IF low-potential idea:
  variant_count = 1
ELSE:
  variant_count = defaults.drafts_per_idea (usually 2-3)
```

### Step 4: Load Idea

The idea card is **injected directly by the orchestrator** in the launch prompt. Parse it from the prompt — do NOT re-read from engram.

If the idea card is not present in the launch prompt:
- Return `status: blocked` — cannot draft without an idea card
- `next_recommended: "content-ideate"` — ideate must run first and orchestrator must inject the card

Parse the idea card to extract:
- Idea number (`idea_id`) and title
- Source (repo, commit/PR ref)
- Angle
- Topic tags
- `format_potential` (V3 — to confirm the requested format is appropriate for this idea)
- Hook draft
- Key insight
- Supporting details

**V3 format guard**: If the requested `format` is NOT in the idea's `format_potential`, note it in risks but proceed — the orchestrator is authoritative on which formats to run.

### Step 5: Retrieve Output Directory

Extract the output directory from the init config. Create the cycle directory if needed:
```bash
mkdir -p {output-dir}/{cycle}
```

Default: `./output` (relative to workspace root — resolved to absolute at init time)

### Step 6: Resolve Platform Rules

The `platform_profile` for this invocation's `format` is **injected directly by the orchestrator**. Use it as-is. Extract formatting rules:

```yaml
# V3 — from the injected platform_profile:
format_type: {post | carousel | article}     # drives format dispatch in Step 6b
char_range: [min, max]                        # for post and article
caption_char_range: [min, max]               # for carousel (caption only)
slides_range: [min, max]                     # for carousel
sections_range: [min, max]                   # for article
hashtag_count: [min, max]
emoji_max: N
cta_style: "..."
formatting_notes: "..."

# V2 fallback — if platform_profile not injected, load from init config:
# platform_profiles[format] yaml block
```

**preferred_length from active mode → adjusts target within char_range**:
- `short`: target lower 40% of char_range
- `medium`: target middle 60% of char_range
- `long`: target upper 40% of char_range

### Step 6b: Format Dispatch

Inspect `platform_profile.format_type` and dispatch to the corresponding generation path in Step 7:

```
CASE platform_profile.format_type:
  "post"     → Step 7A: Post generation (linkedin-post / linkedin-short)
  "carousel" → Step 7B: Carousel slide decomposition (linkedin-carousel)
  "article"  → Step 7C: Article section planning (linkedin-article)
  "series"   → Step 7D: Series multi-post generation (linkedin-post-series)
  unknown    → RETURN ERROR: "Unsupported format_type: {format_type}" — do NOT write any file
```

**CRITICAL**: If `format_type` is not one of the four recognized values (`post`, `carousel`, `article`, `series`), return an error immediately and do NOT produce any output file.

### Step 7: Generate Drafts

Generate the resolved number of variants (from Step 3). Choose the generation path based on `platform_profile.format_type` resolved in Step 6b.

---

#### Step 7A: format_type: post (linkedin-post / linkedin-short)

**UNCHANGED behavior from V2.** Use this path when `platform_profile.format_type == "post"`.

##### Post Structure

Every variant MUST follow this structure:

```
{hook — first line, must follow opening_strategy from resolved active mode}

{body — 3-5 short paragraphs, each 1-3 sentences max}

{insight/takeaway — the core lesson in 1-2 sentences}

{CTA — follow cta_style from platform config}

{hashtags — quantity in hashtag_count range}
```

##### Writing Rules

1. **First line (hook)**: Apply `opening_strategy` from the active mode. Default: start from the problem, challenge, or failure — not from the achievement or the solution.
2. **Tone**: `creator_core.voice` is the base. If `tone_override` is set in the active mode, MERGE it — extend or adjust the voice, never replace it entirely.
3. **Language and register**: Use `creator_core.language`. Technical terms stay in their original language.
4. **Short paragraphs**: 1-3 sentences max per paragraph.
5. **Line breaks between paragraphs**: single empty line between each block.
6. **Specificity**: specific numbers, metrics, or concrete examples from `supporting_details`.
7. **NO generic advice**: every post must reference the SPECIFIC thing from the repo activity.
8. **Emojis**: at most `emoji_max` per post, only where they add clarity. Never decorative.
9. **Post length**: target within `char_range` from platform config (adjusted by preferred_length).
10. **NO anti-patterns**: no `anti_patterns` violations, no `avoid_explicitly` violations, no `recipe.extra_constraints` violations.
11. **Sound like the creator**: `voice` + `positioning` + `identity_note` define the persona.
12. **CTA**: follow `cta_style` from platform config.
13. **Formatting notes**: respect `platform.formatting_notes` if present (e.g., "no markdown headers").

##### Variant Differentiation (format_type: post)

3 variants with GENUINELY different approaches — not rephrased versions of the same text.

**V2 variant strategy resolution**:
```
active_mode.variant_strategies (if mode injected and has variant_strategies)
  └── OR: creator_core.variant_strategies (V1.1 fallback)
        └── OR: built-in default strategy set below
```

**Built-in default variant strategies** (fallback):
| Variant | Approach |
|---------|----------|
| **A** | Lead with the problem/challenge — storytelling approach |
| **B** | Lead with the insight/lesson — teaching approach |
| **C** | Lead with a provocative question or contrarian take — engagement approach |

For `quick-take` mode (2 variants):
| Variant | Approach |
|---------|----------|
| **A** | Direct afirmación → por qué → implicación |
| **B** | Myth-busting: mito común → realidad → takeaway |

Each variant should use a different hook, a different structure or flow, and a different emphasis.

---

#### Step 7B: format_type: carousel (linkedin-carousel)

Use this path when `platform_profile.format_type == "carousel"`.

##### Slide Decomposition Algorithm

```
1. Decide slide count:
   - Decompose idea into discrete points/steps/lessons from supporting_details
   - Count points: N_points
   - Target slides = N_points + 2 (cover slide + CTA slide)
   - Clamp to slides_range from platform_profile (e.g., [5, 10])

2. Plan slide structure:
   Slide 1 (Cover): title (= idea hook reframed as carousel title, impactful 5-8 words)
                    + subtitle (hook context, 10-15 words)
   Slides 2..N-1 (Body): one discrete point per slide
     - Headline: 5-8 words, active voice
     - Body: 2-3 bullet points, 2-3 words each (max words_per_slide_max total per slide)
   Slide N (CTA): action text + creator handle/branding

3. Write the caption (post text accompanying the PDF upload):
   - 200-500 chars (caption_char_range from platform_profile)
   - Teases the carousel content without duplicating slides word-for-word
   - Hashtags in caption ONLY — NOT in slides (3-5 hashtags, from hashtag_count range)
   - Include a question for engagement at the end of the caption

4. Emoji: use emoji_max from platform_profile — carousel slides should use sparingly if at all
```

##### Variant Differentiation (format_type: carousel)

3 variants with different narrative arcs:

| Variant | Narrative Arc |
|---------|--------------|
| **A: Progressive Revelation** | Each slide adds one new layer — reader builds understanding incrementally |
| **B: Problem / Solution** | First half of body slides = problem/pain/challenge; second half = solutions/approach/result |
| **C: Before / After** | Alternating contrast slides — odd slides show "before" state, even slides show "after" improvement |

Each variant uses the SAME slides_count and CTA slide — only the body slide ordering and framing differ.

##### Carousel Output Format (per variant)

```markdown
## Variant A: {narrative_arc_description}

### Caption (post text)
{caption text — 200-500 chars + hashtags + engagement question}

---

### Slide 1: Cover
**Title**: {impact title — 5-8 words}
**Subtitle**: {hook context — 10-15 words}

---

### Slide 2: {Slide Headline}
- {bullet 1 — 2-3 words}
- {bullet 2 — 2-3 words}
- {bullet 3 — 2-3 words}

---

### Slide {N}: CTA
{CTA action text}
{handle / branding}
```

Repeat `## Variant B` and `## Variant C` with the same structural template but different narrative arc.

---

#### Step 7C: format_type: article (linkedin-article)

Use this path when `platform_profile.format_type == "article"`.

##### Section Planning Algorithm

```
1. Decide section count:
   - Base count on idea richness within sections_range from platform_profile (e.g., [3, 6])
   - High content_potential → 4-5 sections
   - Medium content_potential → 3-4 sections
   - Always clamp to sections_range

2. Plan article structure:
   Title: SEO-optimized, ≤ title_max_chars (150 chars)
   Introduction: hook paragraph applying opening_strategy (150-300 chars) — NO H2 header
   H2 Sections 1..N: one angle/sub-topic per section
     - H2 heading: informative, not clickbait; includes concrete technical references
     - Body: paragraphs + lists where applicable; cite specific files, functions, or patterns
   Conclusion: takeaway + CTA question or invitation to comment — NO "## Conclusión" H2 header
   Hashtags: 3-5, placed at end (after conclusion)

3. Depth: char_range [1500, 8000] — use supporting_details as source material
4. Emoji: emoji_max from platform_profile (usually 0 for articles)
```

##### Variant Differentiation (format_type: article)

3 variants with different structural approaches:

| Variant | Structure |
|---------|-----------|
| **A: Narrative Arc** | intro → problem build → resolution → reflection — reads like a story |
| **B: Structured Teaching** | concept → example → implication per section — educational and systematic |
| **C: Opinion Piece** | thesis → evidence → counter-argument → conclusion — opinionated and direct |

Each variant uses the SAME section count and title (or minor title variations) — only the internal structure and tone approach differ.

##### Article Output Format (per variant)

```markdown
## Variant A: {structure_description}

### Article Title
{SEO-optimized title — max 150 chars}

{Introduction — hook paragraph, 150-300 chars, NO H2 header}

## {Section 1 Heading}
{body — paragraphs and lists, concrete technical references}

## {Section 2 Heading}
{body}

## {Section N Heading}
{body}

{Conclusion — takeaway + CTA question or invitation, NO H2 header}

#hashtag1 #hashtag2 #hashtag3
```

Repeat `## Variant B` and `## Variant C` with the same structural template but different structural approach.

---

#### Step 7D: format_type: series (linkedin-post-series)

Use this path when `platform_profile.format_type == "series"`.

##### 1. Resolve series_length

```
series_length = platform_profile.series_length        # profile default (e.g., 4)
IF idea.series_length_hint AND idea.series_length_hint within platform_profile.series_length_range:
  series_length = idea.series_length_hint             # prefer hint if within bounds
IF active_recipe AND active_recipe.series_length:
  series_length = active_recipe.series_length         # recipe wins over everything
```

##### 2. Generate 3 variants (each = complete N-post series)

| Variant | Narrative Arc | Description |
|---------|--------------|-------------|
| **A: Chronological Arc** | Post 1 = context/problem, Posts 2…N-1 = evolution steps, Post N = resolution + reflection | Story unfolds in time order — reader follows the journey |
| **B: Teaching Progression** | Post 1 = concept/why, Posts 2…N-1 = steps/examples, Post N = synthesis/takeaways | Didactic structure — reader builds knowledge incrementally |
| **C: Problem→Solution Chain** | Post 1 = pain point, Posts 2…N-1 = attempts/learnings, Post N = solution + retrospective | Problem-first — reader sees the struggle before the answer |

##### 3. Content continuity rules

Apply these rules to every generated post:

- **Post 1**: MUST stand alone — assume the reader never sees Posts 2+. No forward references ("in my next post…"). Sets the scene/problem independently.
- **Posts 2…N-1**: MAY reference the prior post using a soft callback ("como compartí la semana pasada…", "siguiendo con lo de ayer…") but MUST still deliver standalone value to a reader who joins mid-series.
- **Post N (Final)**: CTA MUST reference back to Post 1 ("si te perdiste el inicio de esta serie…", "empezamos este camino con…"). Include a recap of the arc in 1-2 sentences.
- **Each post independently**: uses `char_range` from platform profile (NOT aggregate series total). Each post has its own hashtags — series may share 1-2 brand hashtags across posts.

##### 4. Variant section format (inside draft file)

```markdown
## Variant A: Chronological Arc — {brief arc description}

### Post 1 of {N}
{full standalone post text — hook, body, insight, CTA, hashtags}

---

### Post 2 of {N}
{full standalone post text — may soft-reference Post 1}

---

### Post {N} of {N} (Final)
{full post text — recap of arc + back-link CTA to Post 1 + hashtags}

---

## Variant B: Teaching Progression — {brief arc description}

### Post 1 of {N}
{full standalone post text}

---

### Post 2 of {N}
...

---

## Variant C: Problem→Solution Chain — {brief arc description}

### Post 1 of {N}
...
```

**IMPORTANT**: The `---` separator between posts is used by the publish phase to split the series. It MUST appear between `### Post X of N` sections and MUST NOT appear within a post's body text.

##### 5. Frontmatter fields

The standard 4 V3 required fields PLUS series-specific fields:

```yaml
---
idea: {idea_title}
idea_id: {idea number}
source: {repo} -- {commit/PR ref}
angle: {angle used}
tags: [{topic_tags}]
cycle: {cycle_name}
generated: {ISO date}
status: draft
format: linkedin-post-series
platform: linkedin-post-series
char_range: [800, 1300]
active_mode: {mode_id or "default"}
active_recipe: {recipe_id or "none"}
variant_count: 3
series_length: {N}
series_arc: "chronological | teaching | problem-solution"
image_brief_hint: ""  # optional — one-line visual concept for the image agent
---
```

> Note: `series_arc` reflects the arc of the **approved** variant at publish time. In the draft file, each variant declares its own arc in the `## Variant X: {Arc Name}` header — the frontmatter `series_arc` field is a placeholder; the publish phase sets the final value based on which variant is approved.

##### 6. File naming (V3 standard)

```
idea-{n}-{slug}-linkedin-post-series.md
```

Example: `idea-2-sdd-workflow-linkedin-post-series.md`

---

#### Low-Potential Ideas (all format types)

If an idea was marked as `low` content potential during ideation:
- Generate only **1 variant** instead of the recipe/mode count
- Flag it in the output: "Low potential — single variant generated"
- It's OK to skip it entirely if the source material is truly insufficient (note this in risks)

#### Voice Enforcement (NON-NEGOTIABLE — applies to ALL format types)

Every draft — post, carousel, and article — MUST reflect the creator config:

- **Tone**: from `voice` field MERGED with `active_mode.tone_override` — never lose the base voice
- **NO forbidden patterns**: hard block against everything in `anti_patterns` AND `avoid_explicitly`
- **No recipe constraint violations**: hard block against `recipe.extra_constraints` items
- **Speak from experience**: "Estuve trabajando en...", "Me pasó que...", "Lo que aprendí fue..."
- **Show the REASONING**: explain WHY a decision was made, not just what was done
- **OK to show vulnerability**: "Al principio no entendía por qué..." or "Me equivoqué en..."
- **Frame through the niche**: `niche` field determines topic framing
- **Reference the stack**: `stack` field for technical specificity
- **Serve the audience**: `audience_goal` + `goals` calibrate depth and CTA
- **Maintain positioning + identity**: `positioning` and `identity_note` define the narrative lens

### Step 8: Apply Extra Constraints (V2)

If an active recipe defines `extra_constraints`, run each draft through them:

```
FOR EACH recipe.extra_constraint:
  |- Does the draft violate it?
  |  -> If yes: REWRITE to comply
  |  -> If cannot be fixed: flag with [NEEDS REVIEW] and note in risks
```

Example: if recipe says "incluir al menos 1 referencia técnica concreta", every draft must have a specific file, function, or pattern mentioned.

### Step 9: Anti-Pattern Check

Before finalizing any draft, run it through the complete filter:

```
FOR EACH draft variant:
  |- Does it contain any anti_patterns? (from creator_core or creator_profile)
  |  -> If yes: REWRITE the offending sentences
  |- Does it match any avoid_explicitly items?
  |  -> If yes: REWRITE or flag for review
  |- Does it violate any recipe.extra_constraints?
  |  -> If yes: REWRITE or flag
  |- Does the hook follow the active mode's opening_strategy?
  |  -> If no: REWRITE the hook
  |- Does the voice match the creator profile (including tone_override)?
  |  -> If no: REWRITE to match
  |- Is it generic enough to apply to anyone?
  |  -> If yes: ADD specific references from supporting details
  |- Does it violate any platform rules? (length, emoji count, hashtag count)
  |  -> If yes: ADJUST to comply
  |- Does it violate formatting_notes from the platform?
  |  -> If yes: ADJUST formatting
```

If a draft cannot pass after one rewrite attempt, flag it with `[NEEDS REVIEW]`.

### Step 10: Save Draft Files

Create one markdown file per idea×format combination in the output directory:

```
{output-dir}/{cycle}/
  idea-{n}-{slug}-{format}.md        ← V3 naming: {format} suffix is REQUIRED
```

Where:
- `{n}` is the idea number (e.g., `1`, `2`)
- `{slug}` is kebab-case from the idea title
- `{format}` is the format string from the invocation (e.g., `linkedin-post`, `linkedin-carousel`, `linkedin-article`)

Example: `idea-1-migrating-from-jest-to-vitest-linkedin-carousel.md`

#### Draft File Format

The frontmatter MUST include all 4 V3 required fields: `format`, `idea_id`, `cycle`, `variant_count`.

```markdown
---
idea: {idea_title}
idea_id: {idea number — e.g., 1}
source: {repo} -- {commit/PR ref}
angle: {angle used}
tags: [{topic_tags}]
cycle: {cycle_name}
generated: {ISO date}
status: draft
format: {format — e.g., linkedin-post | linkedin-carousel | linkedin-article}
platform: {platform id matching the format}
char_range: [{min}, {max}]
active_mode: {mode_id or "default"}
active_recipe: {recipe_id or "none"}
variant_count: {N}
image_brief_hint: ""  # optional — one-line visual concept for the image agent
---

## Variant A: {variant_description}

{full content — complete and ready to copy-paste, using format-specific structure from Step 7}

---

## Variant B: {variant_description}

{full content}

---

## Variant C: {variant_description} (if applicable)

{full content}
```

### Step 11: Save Drafts Summary to Engram

#### 11a. Save format-scoped key (PRIMARY)

```
mem_save(
  title: "content/{cycle}/drafts/{format}",
  topic_key: "content/{cycle}/drafts/{format}",
  type: "architecture",
  project: "{project}",
  content: "{drafts summary for this format — see format below}"
)
```

##### Format-Scoped Summary Format

```markdown
## Drafts: {format} — Cycle: {cycle}
### Generated: {date}
### Format: {format}
### Active Mode: {mode_id}
### Active Recipe: {recipe_id or "none"}
### Ideas Processed: 1
### Total Variants: {M}

---

### Idea {n}: {title}
- **Source**: {repo} -- {ref}
- **Angle**: {angle}
- **Format**: {format}
- **Mode**: {mode_id}
- **File**: `{output-dir}/{cycle}/idea-{n}-{slug}-{format}.md`
- **Variants**: {count}
- **Variant A**: {first 80 chars of hook or title}...
- **Variant B**: {first 80 chars of hook or title}...
- **Variant C**: {first 80 chars of hook or title}... (if applicable)

---

### Quality Notes
- {any issues with this idea×format draft}
- {any variants flagged for review}
- {any recipe constraint violations caught and fixed}
```

#### 11b. Update index key (SECONDARY)

After saving the format key, read the existing index (if any) and merge your entry:

```
# Read existing index (may not exist yet):
mem_search(query: "content/{cycle}/drafts", project: "{project}") → check for existing index

# Save merged index:
mem_save(
  title: "content/{cycle}/drafts",
  topic_key: "content/{cycle}/drafts",
  type: "architecture",
  project: "{project}",
  content: "{updated index — see format below}"
)
```

##### Index Summary Format

```markdown
## Drafts Index — Cycle: {cycle}
### Last Updated: {date}
### Formats Completed: [{list of format names processed so far}]
### Total Draft Files: {N}
### Total Variants: {M}

---

### Format: linkedin-post
**Engram key**: content/{cycle}/drafts/linkedin-post
- idea-{n}-{slug}-linkedin-post.md ({count} variants)

### Format: linkedin-carousel
**Engram key**: content/{cycle}/drafts/linkedin-carousel
- idea-{n}-{slug}-linkedin-carousel.md ({count} variants)

### Format: linkedin-article
**Engram key**: content/{cycle}/drafts/linkedin-article
- idea-{n}-{slug}-linkedin-article.md ({count} variants)

---

### Quality Notes
{aggregate quality notes across all formats processed so far}
```

> Only include format sections for formats that have already been completed and saved.

### Step 12: Handle Edge Cases

- **Idea card not injected**: Return `status: blocked`, `next_recommended: "content-ideate"` — orchestrator must inject the card
- **Format not specified**: Return `status: blocked` — V3 requires a single format per invocation
- **Unknown / unsupported format_type**: Return error immediately — do NOT write any file. Error message: `"Unsupported format_type '{format_type}' for format '{format}' — no output written"`
- **Series: series_length missing or 0**: Use `platform_profile.series_length` default (4). If profile also missing, use 3. Log in risks: "series_length not found — defaulted to {N}"
- **Series: series_length out of series_length_range**: Clamp to range — never go below min or above max
- **Idea is low potential**: Generate 1 variant, flag in risks
- **Creator config missing**: Return `status: blocked` — cannot draft without voice constraints
- **Idea has insufficient supporting details**: Mark `[NEEDS ENRICHMENT]`, flag in risks
- **Output directory creation fails**: Return `status: blocked` with the error
- **Platform config missing**: Apply Compatibility Fallbacks from Section E4
- **Recipe not found in config**: Use default mode and platform, note in risks: "Recipe '{id}' not found — using defaults"
- **V1.1 config detected**: Apply Compatibility Fallbacks, note in skill_resolution
- **Carousel: slide count outside slides_range**: Clamp to range — never go below min or above max
- **Article: section count outside sections_range**: Clamp to range — never go below min or above max

### Step 13: Return Envelope

Per **Section D** from `skills/_shared/content-phase-common.md`:

```markdown
**Status**: {success | partial | blocked | error}
**Summary**: Drafted {M} variants for idea #{idea_id} ({idea_title}), format `{format}`, cycle `{cycle}`. File saved to `{output-dir}/{cycle}/idea-{n}-{slug}-{format}.md`.
**Artifacts**: Engram `content/{cycle}/drafts/{format}` | Engram index `content/{cycle}/drafts` | File: `{output-dir}/{cycle}/idea-{n}-{slug}-{format}.md`
**Next**: content-publish (after all idea×format cells complete)
**Risks**: {e.g., "Idea had weak source material", "1 variant flagged [NEEDS REVIEW]", "V1.1 config — upgrade recommended", or "None"}
**Skill Resolution**: {how skills were resolved — injected, fallback-registry, fallback-path, or none}
```

## Rules

- ALWAYS resolve the full creator config (V2 or V1.1) BEFORE generating drafts — it is your voice DNA
- ALWAYS resolve platform rules from the injected `platform_profile` (V3) or `platform_profiles` (V2) before writing
- ALWAYS use the active mode's `variant_strategies` when injected by orchestrator
- ALWAYS respect `recipe.variant_count` when a recipe is active
- ALWAYS apply `recipe.extra_constraints` as additional guardrails
- ALWAYS apply Compatibility Fallbacks from Section E4 when extended fields are missing
- NEVER produce clickbait hooks — follow `opening_strategy` from the active mode
- NEVER produce generic posts — every post must reference SPECIFIC repo activity
- NEVER violate anti_patterns, avoid_explicitly, or recipe.extra_constraints — filter ruthlessly
- NEVER write any output file when `format_type` is unknown or unsupported — return error only
- `tone_override` MERGES with `voice` — it does NOT replace it
- Variants must be GENUINELY different — different hook, different structure, different emphasis
- Platform rules (length, emoji, hashtags) come from the injected `platform_profile`, not from hardcoded values
- Output file MUST use V3 naming: `idea-{n}-{slug}-{format}.md` — the `{format}` suffix is REQUIRED
- Frontmatter MUST include the 4 V3 required fields: `format`, `idea_id`, `cycle`, `variant_count`
- Engram saves MUST use format-scoped key (`content/{cycle}/drafts/{format}`) AND update the index key (`content/{cycle}/drafts`)
- Include `active_mode` and `active_recipe` in every draft file's frontmatter (V2+)
- Create output directories with `mkdir -p` before writing files
- The `{slug}` in filenames is kebab-case from the idea title
- If an idea has low potential, 1 variant is acceptable — flag it, don't force bad content
- The creator voice is NON-NEGOTIABLE — every word must sound like the user — for ALL format types
- Return envelope per **Section D** from `skills/_shared/content-phase-common.md`
- NEVER behave like the orchestrator — execute directly and return results
