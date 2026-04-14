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
| Draft posts generated | `content/{cycle}/drafts` |
| Published/saved posts | `content/{cycle}/published` |
| Cycle state | `content/{cycle}/state` |

Where `{cycle}` is the date-based cycle name (e.g., `2026-04-12`).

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
Output directory is configured at init time (default: `~/content/drafts`).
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
**Artifacts**: Engram `content/2026-04-12/scan` | `~/content/drafts/2026-04-12/scan.md`
**Next**: content-ideate
**Risks**: None
**Skill Resolution**: injected — 2 skills (go-testing, react-19)
```

## E. Config Schema and Creator Profile Injection

**Purpose**: Ensures voice consistency across ALL text-generating phases (ideate, draft, publish).

### V2 Config Detection

Before loading any profile or platform data, detect the config version:

```
IF config has `creator_core` section:
  → V2 config — read from V2 sections (creator_core, content_modes, platform_profiles)
  → For missing V2 sections, check V1.1 fallbacks per mapping in Section E3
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
