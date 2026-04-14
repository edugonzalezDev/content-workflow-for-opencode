# Content Workflow Phase — Common Protocol

Boilerplate identical across all content workflow phase skills. Sub-agents MUST load this alongside their phase-specific SKILL.md.

Executor boundary: every content phase agent is an EXECUTOR, not an orchestrator. Do the phase work yourself. Do NOT launch sub-agents, do NOT call `delegate`/`task`, and do NOT bounce work back unless the phase skill explicitly says to stop and report a blocker.

## A. Skill Loading

1. Check if the orchestrator injected a `## Project Standards (auto-resolved)` block in your launch prompt. If yes, follow those rules — they are pre-digested compact rules from the skill registry. **Do NOT read any SKILL.md files.**
2. If no Project Standards block was provided, check for `SKILL: Load` instructions. If present, load those exact skill files.
3. If neither was provided, search for the skill registry as a fallback:
   a. `mem_search(query: "skill-registry", project: "{project}")` — if found, `mem_get_observation(id)` for full content
   b. Fallback: read `.atl/skill-registry.md` from the project root if it exists
   c. From the registry's **Compact Rules** section, apply rules whose triggers match your current task.
4. If no registry exists, proceed with your phase skill only.

NOTE: the preferred path is (1) — compact rules pre-injected by the orchestrator. Paths (2) and (3) are fallbacks for backwards compatibility.

## B. Artifact Retrieval (Engram Mode)

**CRITICAL**: `mem_search` returns 300-char PREVIEWS, not full content. You MUST call `mem_get_observation(id)` for EVERY artifact. **Skipping this produces wrong output.**

**Run all searches in parallel** — do NOT search sequentially.

### Topic Key Format

| Artifact | Topic Key |
|----------|-----------|
| Init config (repos, profile, defaults) | `content-init/{project}` |
| Scan results for a cycle | `content/{cycle}/scan` |
| Ideas extracted from scan | `content/{cycle}/ideas` |
| Draft posts generated (index — all formats) | `content/{cycle}/drafts` |
| Draft posts — linkedin-post format | `content/{cycle}/drafts/linkedin-post` |
| Draft posts — linkedin-carousel format | `content/{cycle}/drafts/linkedin-carousel` |
| Draft posts — linkedin-article format | `content/{cycle}/drafts/linkedin-article` |
| Published/saved posts | `content/{cycle}/published` |
| Cycle state | `content/{cycle}/state` |
| Image briefs for a cycle | `content/{cycle}/image-briefs` |

Where `{cycle}` is the date-based cycle name (e.g., `2026-04-12`).

> **V3 note**: `content/{cycle}/drafts` now acts as an **index** over per-format keys. Each draft sub-agent writes to its own `content/{cycle}/drafts/{format}` key. The orchestrator assembles the index from all per-format keys after all agents complete. When only V2 post-only cycles are used, `content/{cycle}/drafts` retains its V2 meaning (single key for all drafts). The per-format keys are NEW V3 additions.

### Retrieval Pattern

```
mem_search(query: "content-init/{project}", project: "{project}") → save ID
mem_search(query: "content/{cycle}/{artifact-type}", project: "{project}") → save ID
```

Then **run all retrievals in parallel**:

```
mem_get_observation(id: {saved_id}) → full content (REQUIRED)
```

Do NOT use search previews as source material.

## C. Artifact Persistence

Every phase that produces an artifact MUST persist it. Skipping this BREAKS the pipeline — downstream phases will not find your output.

### Default Mode: Hybrid (engram + files)

The content workflow uses **hybrid persistence by default**. This means BOTH:

1. **Engram** — for cross-session retrieval and pipeline continuity:
```
mem_save(
  title: "content/{cycle}/{artifact-type}",
  topic_key: "content/{cycle}/{artifact-type}",
  type: "architecture",
  project: "{project}",
  content: "{your full artifact markdown}"
)
```
`topic_key` enables upserts — saving again updates, not duplicates.

2. **Files** — for human review and version control:
Output directory is configured at init time (default: `./output` relative to workspace root, stored as absolute path).
```
{output-dir}/{cycle}/{artifact-type}.md       ← scan, ideas
{output-dir}/{cycle}/posts/{post-slug}.md     ← individual draft posts
{output-dir}/{cycle}/published/{post-slug}.md ← approved/published posts
```

### Init config (special case)

Init config is engram-only (no file output needed):
```
mem_save(
  title: "content-init/{project}",
  topic_key: "content-init/{project}",
  type: "config",
  project: "{project}",
  content: "{config yaml/markdown}"
)
```

## D. Return Envelope

Every phase MUST return a structured envelope to the orchestrator:

- `status`: `success`, `partial`, or `blocked`
- `executive_summary`: 1-3 sentence summary of what was done
- `detailed_report`: (optional) full phase output, or omit if already inline
- `artifacts`: list of artifact keys/paths written
- `next_recommended`: the next content phase to run, or "none"
- `risks`: risks discovered, or "None"
- `skill_resolution`: how skills were loaded — `injected`, `fallback-registry`, `fallback-path`, or `none`

Example:

```markdown
**Status**: success
**Summary**: Scan completed for cycle `2026-04-12`. Found 47 commits across 3 repos.
**Artifacts**: Engram `content/2026-04-12/scan` | `{output-dir}/2026-04-12/scan.md`
**Next**: content-ideate
**Risks**: None
**Skill Resolution**: injected — 2 skills (go-testing, react-19)
```

## E. Config Schema and Creator Profile Injection

**Purpose**: Ensures voice consistency across ALL text-generating phases (ideate, draft, publish).

### Config Version Detection

Before loading any profile or platform data, detect the config version:

```
IF config has `schema_version: "3.0"` OR has `format_fitness` section:
  → V3 config — read from V3 sections (creator_core, content_modes, platform_profiles with format_type,
    content_recipes with formats, format_fitness, defaults.active_formats)
  → Full format-aware pipeline is active
ELSE IF config has `creator_core` section:
  → V2 config — read from V2 sections (creator_core, content_modes, platform_profiles)
  → For missing V2 sections, check V1.1 fallbacks per mapping in Section E3
  → Note (do NOT block): "Config is V2. To use carousel/article formats, re-init with /content-init for V3."
ELSE IF config has `creator_profile` section:
  → V1.1 config — read from V1.1 sections
  → Apply V1.0 Compatibility Fallbacks for any missing extended fields (Section E4)
  → Note (do NOT block): "Config is V1.1. Consider upgrading to V2 with /content-profile."
ELSE:
  → No profile — BLOCK with: "No creator profile found. Run /content-init first."
```

### E1. V2 Config Schema

#### `creator_core` (V2 primary identity)

```yaml
creator_core:
  # --- Required ---
  voice: "tone and style constraints"
  niche: "content domain"
  stack: ["tech1", "tech2", ...]
  anti_patterns: ["forbidden tone 1", ...]
  positioning: "narrative angle"
  audience_goal: "what the audience should take away"

  # --- Strongly recommended ---
  language: "español rioplatense — voseo natural, términos técnicos en inglés"
  goals:
    - "visibilidad"
    - "comunidad"
  avoid_explicitly:
    - "sonar como experto sin contexto real"
    - "debates estériles"
  identity_note: "persona framing — how to frame who's writing"
```

#### `content_modes` (V2 mode presets)

```yaml
content_modes:
  default:
    opening_strategy: "empezar desde el problema — no desde la solución ni desde el logro"
    variant_strategies:
      - "problema -> proceso -> aprendizaje"
      - "insight -> ejemplo concreto -> takeaway"
      - "pregunta honesta -> contexto -> reflexión"
    preferred_length: "medium"

  educational:
    description: "Comparte aprendizajes técnicos con profundidad"
    opening_strategy: "empezar desde el problema o el error"
    tone_override: "más reflexivo, didáctico"
    variant_strategies:
      - "problema → proceso → aprendizaje"
      - "error → diagnóstico → solución → reflexión"
      - "pregunta honesta → exploración → conclusión"
    preferred_length: "medium"

  story:
    description: "Narrativa personal del proceso"
    opening_strategy: "empezar desde el momento de frustración o duda"
    tone_override: "más personal, vulnerable"
    variant_strategies:
      - "situación → complicación → resolución"
      - "antes → momento de quiebre → después"
      - "expectativa → realidad → aprendizaje"
    preferred_length: "long"

  quick-take:
    description: "Opinión breve y directa"
    opening_strategy: "empezar con la afirmación principal — sin rodeos"
    tone_override: "más directo, opinativo"
    variant_strategies:
      - "afirmación → por qué → implicación"
      - "mito común → realidad → takeaway"
    preferred_length: "short"
```

#### `platform_profiles` (V2 platform config)

```yaml
platform_profiles:
  linkedin:
    enabled: true
    char_range: [800, 1300]
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: "pregunta abierta o invitación a compartir experiencia"
    formatting_notes: "párrafos cortos, espaciado generoso, no usar markdown headers"

  linkedin-short:
    enabled: true
    base: "linkedin"
    char_range: [400, 800]
    hashtag_count: [2, 4]
    cta_style: "invitación breve — una línea"
```

> **V3 addition**: Each platform profile gains a `format_type` field (`post | carousel | article`). See Section F for full V3 schema details.

#### `content_recipes` (V2 production bundles)

```yaml
content_recipes:
  technical-depth:
    description: "Post técnico profundo"
    mode: "educational"
    platforms: ["linkedin"]
    angles: ["lección-aprendida", "decision-de-arquitectura", "patron-descubierto"]
    variant_count: 3
    min_supporting_details: "medium"
    extra_constraints:
      - "incluir al menos 1 referencia técnica concreta"

  quick-take:
    description: "Opinión breve"
    mode: "quick-take"
    platforms: ["linkedin-short"]
    angles: ["lección-aprendida", "mejora-dx"]
    variant_count: 2
    min_supporting_details: "low"
    extra_constraints:
      - "máximo 2 párrafos en el cuerpo"
```

> **V3 addition**: Each recipe gains a `formats` field (e.g., `formats: ["linkedin-post", "linkedin-carousel"]`). If `formats` is absent, the system MUST treat the recipe as `formats: ["linkedin-post"]`. See Section F for full V3 schema details.

### E2. Cycle Context (injected by orchestrator)

When the orchestrator launches a sub-agent, it MAY inject:

```
## Active Mode
mode_id: {educational | story | quick-take | default}
{full mode yaml}

## Active Recipe
recipe_id: {recipe_id or "none"}
{full recipe yaml or "none"}
```

If injected, use it directly without re-reading from config. The orchestrator already resolved the precedence.

If NOT injected, the sub-agent must resolve from the init config using the precedence rules in Section E5.

### E3. V1.1 → V2 Field Mapping

When reading a V2 config, these are the primary fields. When a V2 field is missing, look at the V1.1 fallback:

| V2 field | V1.1 fallback |
|----------|---------------|
| `creator_core.voice` | `creator_profile.voice` |
| `creator_core.language` | `creator_profile.language` |
| `creator_core.niche` | `creator_profile.niche` |
| `creator_core.stack` | `creator_profile.stack` |
| `creator_core.anti_patterns` | `creator_profile.anti_patterns` |
| `creator_core.avoid_explicitly` | `creator_profile.avoid_explicitly` |
| `creator_core.positioning` | `creator_profile.positioning` |
| `creator_core.identity_note` | `creator_profile.identity_note` |
| `creator_core.audience_goal` | `creator_profile.audience_goal` |
| `creator_core.goals` | `creator_profile.goals` |
| `content_modes.default.opening_strategy` | `creator_profile.opening_strategy` |
| `content_modes.default.variant_strategies` | `creator_profile.variant_strategies` |
| Platform data | `platforms.linkedin.*` |

### E4. Compatibility Fallbacks (V1.1 or missing fields)

When ANY field is missing (V1.1 config or incomplete V2), apply these fallbacks — never block on missing optional fields:

| Missing field | Fallback |
|---|---|
| `language` / `creator_core.language` | Assume "español rioplatense, profesional" |
| `opening_strategy` / `content_modes.default.opening_strategy` | Lead with the problem or challenge |
| `goals` / `creator_core.goals` | Assume: visibilidad, comunidad |
| `content_angles` / recipe angles | Use built-in default angle list from the phase skill |
| `variant_strategies` / mode variant_strategies | Use built-in 3-variant fallback strategy set |
| `avoid_explicitly` / `creator_core.avoid_explicitly` | Defer to `anti_patterns` only |
| `identity_note` / `creator_core.identity_note` | Use `positioning` as persona frame |
| `tone_override` (active mode) | No tone modification — use core voice as-is |
| `variant_count` (recipe) | Default: 2-3 variants per idea |
| `extra_constraints` (recipe) | No additional constraints |
| `platform_profiles` | Assume `linkedin` with defaults: 800-1300 chars, 3-5 hashtags, max 3 emojis |
| `content_modes` | Use built-in `default` mode |
| `content_recipes` | No recipe active — use defaults |
| `format_potential` (idea card) | Treat as `["linkedin-post"]` — linkedin-post is the universal fallback format |
| `recipe.formats` | Treat as `["linkedin-post"]` — recipe constrains to post-only by default |
| `defaults.active_formats` | Treat as `["linkedin-post"]` |

### E5. Resolution Precedence (when NOT injected by orchestrator)

```
1. Active Recipe (from cycle state or `--recipe` flag)
   └── recipe.mode → content_modes[mode]
   └── recipe.platforms → platform_profiles[platform]
   └── recipe.angles → preferred angles for ideation
   └── recipe.variant_count → overrides drafts_per_idea
   └── recipe.extra_constraints → additional guardrails

2. Active Mode override (from cycle state or `--mode` flag, no recipe)
   └── mode.opening_strategy → overrides core
   └── mode.tone_override → merged with creator_core.voice
   └── mode.variant_strategies → overrides defaults
   └── mode.preferred_length → soft length preference

3. Platform override (from cycle state or `--platform` flag)
   └── platform_profiles[platform] → char_range, hashtag_count, emoji_max, cta_style

4. Defaults (no flags)
   └── mode: content_modes.default (or built-in)
   └── platform: platform_profiles.linkedin (or V1.1 platforms.linkedin)

5. Legacy fallback (V1.1 config, no V2 sections)
   └── creator_profile fields directly
   └── Compatibility Fallbacks for missing fields
```

### E6. Injection Rules by Phase

1. **content-ideate**: Use `creator_core.voice`, `niche`, `anti_patterns`, `avoid_explicitly` to filter. Use active mode's `opening_strategy` for hook framing. Use recipe's `angles` as preferred angles. Use recipe's `min_supporting_details` to filter weak ideas.

2. **content-draft**: Inject FULL resolved config. Every draft MUST reflect:
   - `creator_core.voice` + `active_mode.tone_override` in tone and word choice
   - `active_mode.opening_strategy` for hook structure
   - `creator_core.niche` in topic framing
   - `creator_core.stack` in technical references
   - `creator_core.anti_patterns` + `creator_core.avoid_explicitly` as hard constraints
   - `creator_core.positioning` + `creator_core.identity_note` as narrative lens
   - `creator_core.audience_goal` + `creator_core.goals` for depth and CTA
   - `active_mode.variant_strategies` for variant structure (overrides core defaults)
   - `recipe.extra_constraints` as additional guardrails (if recipe active)
   - `recipe.variant_count` for how many variants to produce (if recipe active)
   - `platform_profiles[platform]` for length, emoji, hashtag, and CTA rules

3. **content-publish**: Verify with `creator_core.anti_patterns` + `creator_core.avoid_explicitly`. Use `platform_profiles[platform]` for output metadata.

### E7. Anti-Pattern Enforcement

If any generated text matches an `anti_patterns` OR `avoid_explicitly` entry OR any `recipe.extra_constraints` violation, the phase MUST:
- Flag it in the return envelope under `risks`
- Either rewrite the offending section or mark it for human review
- NEVER silently pass anti-pattern content downstream

## F. V3 Contract (schema_version: "3.0")

This section documents all V3 additions introduced by the **atomic-content-linkedin** change. All downstream skills (content-init, content-ideate, content-draft, orchestrator, content-publish) MUST comply with this contract when operating on a V3 config.

### F1. Schema Marker

V3 configs MUST carry the top-level marker:

```yaml
schema_version: "3.0"
```

Absence of this marker means V2 or older. V3 detection logic: see "Config Version Detection" in Section E.

### F2. V3 Schema Fields

| Field | Location in Config | Type | Description |
|-------|--------------------|------|-------------|
| `schema_version` | top-level | string | Must be `"3.0"` for V3 configs |
| `defaults.active_formats` | `defaults` block | list of strings | Default format set used when no recipe `formats` field is present. E.g., `["linkedin-post"]` |
| `format_type` | `platform_profiles.{profile_id}` | string | Drives generation logic in content-draft. Values: `post \| carousel \| article \| series` |
| `formats` | `content_recipes.{recipe_id}` | list of strings | Constrains which formats are available during ideation for this recipe. E.g., `["linkedin-post", "linkedin-carousel"]` |
| `format_fitness` | top-level section | map | User-configurable thresholds that determine if an idea qualifies for each format |
| `format_potential` | Idea card (ideation output) | list of strings | Ordered list of formats this idea qualifies for, e.g., `["linkedin-post", "linkedin-carousel"]`. Best fit first. |
| `format_fitness_notes` | Idea card (ideation output) | string | Brief justification for each format included/excluded, e.g., `"carousel: 4 discrete points found (≥3 threshold)"` |
| `active_formats` | Cycle state | list of strings | Resolved format set for this cycle — from recipe `formats` OR `defaults.active_formats` |

### F3. File Naming Convention (V3)

V3 introduces a `{format}` suffix to output filenames to distinguish per-format files.

| Stage | V2 naming | V3 naming |
|-------|-----------|-----------|
| Draft files | `idea-{n}-{slug}.md` | `idea-{n}-{slug}-{format}.md` |
| Final files | `post-{n}-{slug}.md` | `post-{n}-{slug}-{format}.md` |

Where `{format}` is one of: `linkedin-post`, `linkedin-carousel`, `linkedin-article`, `linkedin-post-series`.

Examples:
- `idea-1-jwt-refactor-linkedin-post.md`
- `idea-1-jwt-refactor-linkedin-carousel.md`
- `post-2-deploy-pipeline-linkedin-article.md`

**Image brief naming** (added by `content-image` phase, stored alongside final files):

| Brief type | Pattern | Example |
|------------|---------|---------|
| Post image brief | `images/{post-slug}/image-brief.md` | `images/post-1-jwt-refactor-linkedin-post/image-brief.md` |
| Carousel cover brief | `images/{post-slug}/image-brief.md` | `images/post-2-sdd-carousel/image-brief.md` |
| Carousel slide brief | `images/{post-slug}/slide-{N}-brief.md` | `images/post-2-sdd-carousel/slide-2-brief.md` |
| Series visual identity | `images/{post-slug}-series/visual-identity-brief.md` | `images/post-3-auth-series/visual-identity-brief.md` |
| Series per-post brief | `images/{post-slug}-series/p{N}-brief.md` | `images/post-3-auth-series/p1-brief.md` |

Where `{post-slug}` matches the final file name without the `.md` extension (e.g., `post-1-jwt-refactor-linkedin-post`).

**Series naming exception**: `linkedin-post-series` final files use a **subdirectory** instead of a single flat file:

```
final/post-{n}-{slug}-series/    ← subdirectory
  p1.md
  p2.md
  ...
  pN.md
```

Example: `final/post-2-sdd-workflow-series/p1.md` through `p4.md`

The draft file still uses the standard flat naming: `idea-{n}-{slug}-linkedin-post-series.md` (no subdirectory for drafts).

### F4. Fallback Rules

These fallbacks MUST be applied by ALL V3-aware phases. They are also listed in Section E4 for completeness.

| Condition | Fallback |
|-----------|----------|
| Idea card is missing `format_potential` | Treat as `["linkedin-post"]` |
| Recipe is missing `formats` field | Treat as `["linkedin-post"]` |
| `defaults.active_formats` is absent | Treat as `["linkedin-post"]` |
| No format passes fitness thresholds for an idea | Assign `["linkedin-post"]` — linkedin-post is the universal fallback (always passes) |

**Critical rule**: `linkedin-post` is ALWAYS a valid format for any idea. No idea should ever end up with an empty `format_potential` list.

**Series is NOT a fallback**: `linkedin-post-series` is NEVER automatically assigned as a fallback. It must be explicitly present in `active_formats` (via `--series` flag or recipe `formats` field) AND must pass fitness thresholds in Step 7b. Only `linkedin-post` is the universal fallback format.

### F5. Topic Key Map (V3 additions)

The following keys are NEW in V3. They supplement (not replace) the V2 key `content/{cycle}/drafts`.

| Artifact | Topic Key | V2 or V3 |
|----------|-----------|----------|
| Drafts index (all formats combined) | `content/{cycle}/drafts` | V2 key — **updated meaning** in V3: now acts as index over per-format keys |
| linkedin-post drafts | `content/{cycle}/drafts/linkedin-post` | **NEW V3** |
| linkedin-carousel drafts | `content/{cycle}/drafts/linkedin-carousel` | **NEW V3** |
| linkedin-article drafts | `content/{cycle}/drafts/linkedin-article` | **NEW V3** |
| linkedin-post-series drafts | `content/{cycle}/drafts/linkedin-post-series` | **NEW V3** |
| Image briefs | `content/{cycle}/image-briefs` | **NEW V4** |

**Write pattern** (content-draft V3): Each draft sub-agent writes to its own `content/{cycle}/drafts/{format}` key.

**Index pattern** (orchestrator V3): After all draft agents complete, the orchestrator reads each `content/{cycle}/drafts/{format}` key and assembles the `content/{cycle}/drafts` index.

**Read pattern** (content-publish V3): Read `content/{cycle}/drafts` for the full list of all approved drafts across formats. For format-specific filtering, read `content/{cycle}/drafts/{format}` directly.

## F6. V4 Contract (schema_version: "4.0")

This section documents all V4 additions introduced by the **content-image-gen** change. All downstream skills (content-init, content-image, orchestrator) MUST comply with this contract when operating on a V4 config.

### F6.1. Schema Marker

V4 configs MUST carry the top-level marker:

```yaml
schema_version: "4.0"
```

V4 is ONLY written when `visual_identity` is collected. V3 configs without `visual_identity` remain fully valid — they do NOT need to upgrade to V4. Absence of `schema_version: "4.0"` means V3 or older; image generation MUST use the neutral/professional fallback (see F6.3).

### F6.2. V4 Schema Fields — `visual_identity`

The `visual_identity` section is OPTIONAL and top-level:

```yaml
visual_identity:
  style: "flat-illustration"        # photo-realistic | flat-illustration | 3D-render | typographic | abstract
  mood: ""                           # e.g. "technical, approachable, builder energy"
  primary_color: ""                  # hex or descriptive (e.g. "#1A73E8" or "deep blue")
  secondary_color: ""
  accent_color: ""
  content_focus: ""                  # subjects that appear (code, people, diagrams, etc.)
  avoid_elements: []                 # hard no's — e.g. ["stock photos", "corporate handshakes"]
  typography_in_images: false        # true if brand uses text overlays in images
  font_mood: ""                      # populated only when typography_in_images: true (e.g. "bold sans-serif, confident")
```

**Rule**: `schema_version: "4.0"` MUST be written when and only when `visual_identity` is collected and non-empty. When the user skips visual identity collection, the config version MUST remain as `"3.0"` (or the existing version) — it MUST NOT be bumped.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `style` | string | yes (when visual_identity present) | Overall visual aesthetic |
| `mood` | string | yes (when visual_identity present) | Emotional tone of imagery |
| `primary_color` | string | recommended | Brand primary color |
| `secondary_color` | string | optional | Brand secondary color |
| `accent_color` | string | optional | Brand accent color |
| `content_focus` | string | recommended | Subjects/motifs to include |
| `avoid_elements` | list of strings | recommended | Hard exclusions for image generation |
| `typography_in_images` | boolean | yes (when visual_identity present) | Whether text overlays are used |
| `font_mood` | string | conditional | Required when `typography_in_images: true` |

### F6.3. Fallback Rule

**Missing `visual_identity` is NOT an error.** When `visual_identity` is absent (V3 config, skipped during init, or pre-V4 config):

- Image generation MUST proceed using neutral/professional defaults
- Default style: `flat-illustration`
- Default mood: `professional, clear, approachable`
- Default palette: `neutral blues, grays, white`
- Default avoid: `stock photo clichés, generic business imagery, lorem ipsum text`
- All prompt content is derived from the post body alone

This fallback applies to ALL format_type values (post, carousel, article, series). NO phase should block or return an error solely because `visual_identity` is absent.
