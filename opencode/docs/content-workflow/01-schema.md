# Content Workflow V4 — Config Schema

## Schema Versions

| Version | Description |
|---------|-------------|
| `1.0` | Original: flat `creator_profile` + `platforms` |
| `1.1` | Extended profile fields added |
| `2.0` | V2 structure: `creator_core`, `content_modes`, `platform_profiles`, `content_recipes` |
| `3.0` | V3 additions: `format_type` in platform_profiles, `formats` in recipes, `format_fitness`, `defaults.active_formats`; new profiles: carousel, article, series |
| `4.0` | V4 addition: `visual_identity` (optional) |

All V1.1 and V2/V3 configs continue to work. V4 only adds a new optional section — no breaking changes. When `visual_identity` is absent, the image phase uses neutral/professional defaults and is never blocked.

---

## Full V4 Config Schema

```yaml
## Content Workflow Config

**Project**: {project-name}
**Schema version**: 4.0
**Initialized**: {ISO date}
**Updated**: {ISO date}

### Repositories
- `/path/to/repo1` — repo-name-1
- `/path/to/repo2` — repo-name-2

### Output Directory
- `/absolute/path/to/output`

### Defaults
defaults:
  scan_window: "1 week"
  cycle_naming: "YYYY-MM-DD"
  drafts_per_idea: 2-3
  execution_mode: "interactive"
  active_formats: ["linkedin-post"]    # V3 — fallback formats when recipe has no formats field

### Creator Core
creator_core:
  # --- Identity (always required) ---
  voice: "directa, honesta, con criterio; sin hype ni humo"
  language: "español rioplatense — voseo natural, términos técnicos en inglés"
  niche: "desarrollo fullstack con criterio operativo"
  stack:
    - "TypeScript/Node"
    - "React"
    - "arquitectura"
    - "IA aplicada"
  anti_patterns:
    - "hype"
    - "humo"
    - "clickbait"
  avoid_explicitly:
    - "sonar como experto sin contexto real"
    - "debates estériles"
    - "hype y buzzwords sin sustancia"
  positioning: "constructor en proceso — comparte aprendizajes reales mientras construye"
  identity_note: "muestra potencial e ingenio, no autoridad de experto"
  audience_goal: "que el lector vea criterio real, no humo — y se sienta identificado"
  goals:
    - "visibilidad"
    - "comunidad"
    - "motivación para seguir construyendo en público"

### Content Modes
content_modes:
  educational:
    description: "Comparte aprendizajes técnicos con profundidad"
    opening_strategy: "empezar desde el problema o el error — no desde la solución"
    tone_override: "más reflexivo, didáctico"
    variant_strategies:
      - "problema → proceso → aprendizaje"
      - "error → diagnóstico → solución → reflexión"
      - "pregunta honesta → exploración → conclusión"
    preferred_length: "medium"

  story:
    description: "Narrativa personal sobre el proceso de construcción"
    opening_strategy: "empezar desde el momento de frustración o duda"
    tone_override: "más personal, vulnerable"
    variant_strategies:
      - "situación → complicación → resolución"
      - "antes → momento de quiebre → después"
      - "expectativa → realidad → aprendizaje"
    preferred_length: "long"

  quick-take:
    description: "Opinión o insight breve y directo"
    opening_strategy: "empezar con la afirmación principal — sin rodeos"
    tone_override: "más directo, opinativo"
    variant_strategies:
      - "afirmación → por qué → implicación"
      - "mito común → realidad → takeaway"
    preferred_length: "short"

  default:
    description: "Modo base — hereda de creator_core sin sobreescrituras"
    opening_strategy: "empezar desde el problema — no desde la solución ni desde el logro"
    variant_strategies:
      - "problema -> proceso -> aprendizaje"
      - "insight -> ejemplo concreto -> takeaway"
      - "pregunta honesta -> contexto -> reflexión"
    preferred_length: "medium"

### Platform Profiles  (V3 — includes format_type)
platform_profiles:
  linkedin:
    enabled: true
    format_type: post              # V3 — drives format dispatch in draft and publish
    char_range: [800, 1300]
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: "pregunta abierta o invitación a compartir experiencia"
    formatting_notes: "párrafos cortos, espaciado generoso, no usar markdown headers"

  linkedin-short:
    enabled: true
    format_type: post              # V3
    base: "linkedin"
    char_range: [400, 800]
    hashtag_count: [2, 4]
    cta_style: "invitación breve — una línea"
    formatting_notes: "versión compacta para quick-takes"

  linkedin-carousel:               # V3 — new
    enabled: true
    format_type: carousel          # V3
    slides_range: [5, 10]
    words_per_slide_max: 30
    caption_char_range: [200, 500]
    hashtag_count: [3, 5]
    emoji_max: 2
    cta_style: "CTA en slide final + pregunta en caption"
    formatting_notes: "una idea por slide; headline 5-8 palabras; bullets de 2-3 palabras"

  linkedin-article:                # V3 — new
    enabled: true
    format_type: article           # V3
    title_max_chars: 150
    char_range: [1500, 8000]
    sections_range: [3, 6]
    hashtag_count: [3, 5]
    emoji_max: 0
    cta_style: "conclusión con pregunta o invitación a comentar"
    formatting_notes: "usar H2 para secciones principales; listas numeradas donde aplique"

  linkedin-post-series:            # V3 — new
    enabled: true
    format_type: series            # V3
    series_length: 4               # default posts per series
    series_length_range: [2, 7]   # allowed range
    char_range: [800, 1300]        # per-post char range (NOT aggregate)
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: "cada post tiene CTA propio; el último hace link-back a post-1"
    formatting_notes: "párrafos cortos; cada post funciona solo Y como parte de la serie"

### Content Recipes  (V3 — includes formats field)
content_recipes:
  technical-depth:
    description: "Post técnico profundo para audiencias de desarrollo"
    mode: "educational"
    platforms: ["linkedin"]
    formats: ["linkedin-post", "linkedin-carousel"]   # V3 — which formats to produce
    angles:
      - "lección-aprendida"
      - "decision-de-arquitectura"
      - "patron-descubierto"
    variant_count: 3
    min_supporting_details: "medium"
    extra_constraints:
      - "incluir al menos 1 referencia técnica concreta (archivo, función, patrón)"
      - "explicar el razonamiento detrás de la decisión, no solo el resultado"

  quick-take:
    description: "Opinión breve y directa — bajo esfuerzo, alta frecuencia"
    mode: "quick-take"
    platforms: ["linkedin-short"]
    formats: ["linkedin-post"]     # V3 — post only for quick takes
    angles:
      - "lección-aprendida"
      - "mejora-dx"
    variant_count: 2
    min_supporting_details: "low"
    extra_constraints:
      - "máximo 2 párrafos en el cuerpo"

  personal-story:
    description: "Historia personal del proceso de construcción"
    mode: "story"
    platforms: ["linkedin"]
    formats: ["linkedin-post", "linkedin-article"]    # V3
    angles:
      - "antes-despues"
      - "error-que-me-enseno"
      - "lección-aprendida"
    variant_count: 3
    min_supporting_details: "high"
    extra_constraints:
      - "incluir un momento de vulnerabilidad o duda real"
      - "no terminar con una solución perfecta — mostrar el proceso"

  deep-dive:                       # V3 — new recipe
    description: "Artículo profundo de LinkedIn"
    mode: "educational"
    platforms: ["linkedin-article"]
    formats: ["linkedin-article", "linkedin-post"]   # V3
    angles:
      - "decision-de-arquitectura"
      - "patron-descubierto"
      - "leccion-aprendida"
    variant_count: 3
    min_supporting_details: "high"
    extra_constraints:
      - "mínimo 3 secciones con H2"
      - "incluir referencias técnicas concretas en cada sección"
      - "conclusión con reflexión transferible"

### Format Fitness  (V3 — new section)
format_fitness:
  linkedin-carousel:
    min_discrete_points: 3         # minimum distinct lessons/steps/components
    min_content_potential: medium
    preferred_angles:
      - "antes-despues"
      - "patron-descubierto"
      - "decision-de-arquitectura"
  linkedin-article:
    min_supporting_details: high
    min_content_potential: high
    preferred_angles:
      - "decision-de-arquitectura"
      - "leccion-aprendida"
      - "patron-descubierto"
  linkedin-post:
    min_content_potential: low     # always available — universal fallback
  linkedin-post-series:
    min_sequential_phases: 2       # minimum ordered steps where sequence matters
    min_content_potential: medium
    preferred_angles:
      - "antes-despues"
      - "patron-descubierto"
      - "error-que-me-enseno"

### Visual Identity  (V4 — optional section; schema_version: "4.0" when present)
visual_identity:
  style: "flat-illustration"       # flat-illustration | photo-realistic | 3D-render | typographic | abstract
  mood: "técnico, cercano, energía builder"
  primary_color: "#1A73E8"
  secondary_color: "#F5F5F5"
  accent_color: "#FF6B35"
  content_focus: "código, diagramas, personas trabajando"
  avoid_elements:
    - "fotos de stock"
    - "apretón de manos corporativo"
    - "lorem ipsum text"
  typography_in_images: false
  font_mood: ""                    # only when typography_in_images: true
```

---

## V1.1 → V2/V3/V4 Compatibility Mapping

V1.1 configs have a flat `creator_profile` section. Newer versions add sections alongside but do NOT require migrating `creator_profile`. The mapping:

| V1.1 path | V2+ equivalent | Behavior |
|-----------|----------------|----------|
| `creator_profile.voice` | `creator_core.voice` | V2+ takes precedence if present; fallback to V1.1 |
| `creator_profile.language` | `creator_core.language` | Same |
| `creator_profile.niche` | `creator_core.niche` | Same |
| `creator_profile.stack` | `creator_core.stack` | Same |
| `creator_profile.anti_patterns` | `creator_core.anti_patterns` | Same |
| `creator_profile.avoid_explicitly` | `creator_core.avoid_explicitly` | Same |
| `creator_profile.positioning` | `creator_core.positioning` | Same |
| `creator_profile.identity_note` | `creator_core.identity_note` | Same |
| `creator_profile.audience_goal` | `creator_core.audience_goal` | Same |
| `creator_profile.goals` | `creator_core.goals` | Same |
| `creator_profile.content_angles` | Used as fallback angles in modes | Per-mode in V2+ |
| `creator_profile.variant_strategies` | `content_modes.default.variant_strategies` | Per-mode in V2+ |
| `creator_profile.opening_strategy` | `content_modes.default.opening_strategy` | Per-mode in V2+ |
| `platforms.linkedin.*` | `platform_profiles.linkedin.*` | V2+ takes precedence if present; fallback to V1.1 |

### Version Detection Algorithm (used by all skills)

```
IF config has `creator_core` section:
  IF schema_version == "4.0" AND config has `visual_identity`:
    → V4 config — visual_identity available for image phase
  ELIF schema_version == "3.0" OR config has `format_fitness`:
    → V3 config — multi-format drafting available
  ELSE:
    → V2 config — modes and recipes available
  → For missing sections, check V1.1 fallbacks per mapping above

ELSE IF config has `creator_profile` section:
  → V1.1 config — read from V1.1 sections
  → Apply V1.0 Compatibility Fallbacks for any missing extended fields
  → Notify (do NOT block): "Config is V1.1. Consider upgrading to V2 with /content-profile."

ELSE:
  → No profile — BLOCK with: "No creator profile found. Run /content-init first."
```

---

## V3 Format Fields Detail

### `format_type` in Platform Profiles

Every platform profile MUST have a `format_type` field. This drives format dispatch in the draft and publish phases:

| format_type | Platforms | Content structure |
|-------------|-----------|------------------|
| `post` | `linkedin`, `linkedin-short` | Hook + body + insight + CTA + hashtags |
| `carousel` | `linkedin-carousel` | Caption + N slides (cover, body slides, CTA slide) |
| `article` | `linkedin-article` | Title + intro + H2 sections + conclusion + hashtags |
| `series` | `linkedin-post-series` | N standalone posts (2–7), split into subdirectory at publish |

### `formats` in Recipes

Each recipe has a `formats` list that controls which output formats are produced:

```yaml
technical-depth:
  formats: ["linkedin-post", "linkedin-carousel"]
  # For each idea that passes format_fitness for carousel → produces both a post AND a carousel
```

When the recipe has no `formats` field (V2 recipes): falls back to `defaults.active_formats`.

### `format_potential` on Idea Cards (set by ideate phase)

The ideate phase evaluates each idea against `format_fitness` thresholds and tags each card:

```markdown
**format_potential**: [linkedin-post, linkedin-carousel]
**format_fitness_notes**: "post: ✓ always fits | carousel: ✓ 4 discrete points (≥3 threshold) | article: ✗ supporting details medium (needs high)"
```

`linkedin-post` is the universal fallback — it is ALWAYS included in `format_potential`.

### `linkedin-post-series` — Series Format

Series is a special format: each draft produces N complete posts (not one). At publish:

1. The approved variant is split into N posts on `---` separators between `### Post X of N` headers
2. A subdirectory is created: `final/post-{n}-{slug}-series/`
3. Each post becomes `p1.md` through `pN.md` — each with its own frontmatter, char validation, and publish instruction

Series is NEVER a fallback — requires explicit activation via `--series` flag or a recipe with `linkedin-post-series` in its `formats`.

---

## Resolution Precedence (for /content-new cycles)

```
1. --formats flag (highest — overrides all format resolution)
   └── active_formats = split(--formats arg, ",")

2. --series flag (additive — adds series to already-resolved formats)
   └── base_formats = recipe.formats OR defaults.active_formats
       active_formats = base_formats + ["linkedin-post-series"]

3. Recipe formats field
   └── active_formats = recipe.formats

4. Defaults
   └── active_formats = defaults.active_formats (e.g., ["linkedin-post"])

5. Recipe/mode/platform resolution (same as V2):
   recipe → mode → platform → defaults → V1.1 fallback
```

---

## V4 Visual Identity

When `visual_identity` is present in the config (schema_version: 4.0):

- The orchestrator reads it and injects it into the content-image sub-agent launch prompt
- The content-image agent uses it for all image prompts: style, mood, palette, elements to avoid
- When `visual_identity` is absent (V3 or earlier config): content-image uses neutral/professional defaults — this is NOT an error

Collected fields:

| Field | Required | Description |
|-------|----------|-------------|
| `style` | Yes | Visual style: `flat-illustration`, `photo-realistic`, `3D-render`, `typographic`, `abstract` |
| `mood` | Yes | Emotional tone (e.g., "técnico, cercano, energía builder") |
| `primary_color` | Optional | Hex or descriptive (e.g., `#1A73E8` or `"azul profundo"`) |
| `secondary_color` | Optional | — |
| `accent_color` | Optional | — |
| `content_focus` | Optional | What appears in images (e.g., "código, personas, diagramas") |
| `avoid_elements` | Optional | List of elements to exclude from all prompts |
| `typography_in_images` | Yes | `true` / `false` — whether text overlays appear |
| `font_mood` | Conditional | Only when `typography_in_images: true` |

---

## Minimal Valid Config per Version

**Minimal V2 config**:
```yaml
creator_core:
  voice: "..."
  niche: "..."
  stack: [...]
  anti_patterns: [...]
  positioning: "..."
  audience_goal: "..."
```

**Minimal V3 config** (adds format support):
```yaml
# All V2 fields above, PLUS:
defaults:
  active_formats: ["linkedin-post"]
platform_profiles:
  linkedin:
    format_type: post
    char_range: [800, 1300]
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: "..."
format_fitness:
  linkedin-post:
    min_content_potential: low
```

**Minimal V4 config** (adds image generation):
```yaml
# All V3 fields above, PLUS:
visual_identity:
  style: "flat-illustration"
  mood: "..."
```

---

## Upgrading Configs

### V2 → V3

Run `/content-profile` and choose "migrate to V3". Or manually:
1. Add `format_type: post` to existing `linkedin` and `linkedin-short` platform profiles
2. Add new platform profiles: `linkedin-carousel`, `linkedin-article`, `linkedin-post-series`
3. Add `formats` field to existing recipes
4. Add new `deep-dive` recipe
5. Add `format_fitness` section
6. Add `defaults.active_formats: ["linkedin-post"]`
7. Update `schema_version` to `"3.0"`

### V3 → V4

Run `/content-init` and answer "yes" when asked about visual identity. Or manually:
1. Add `visual_identity` section with at minimum `style` and `mood` fields
2. Update `schema_version` to `"4.0"`

### V1.1 → V2

Run `/content-profile` and choose "add V2 sections". The V1.1 `creator_profile` and `platforms` sections can stay as fallbacks indefinitely.
