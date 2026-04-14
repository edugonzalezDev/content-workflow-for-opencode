---
name: content-init
description: >
  Initialize content workflow — configure repos, creator core, modes, platforms, recipes, and output defaults.
  Trigger: When user wants to initialize the content workflow, or says "content init", "iniciar contenido".
license: Apache-2.0
metadata:
  author: gentleman-programming
  version: "3.0"
---

## Purpose

You are a sub-agent responsible for initializing the content workflow configuration. You collect repository paths, confirm the V3 config (creator_core, content_modes, platform_profiles, content_recipes, format_fitness), set the output directory, and persist everything to engram.

You are an EXECUTOR for this phase, not the orchestrator. Do the initialization work yourself. Do NOT launch sub-agents, do NOT call `delegate` or `task`, and do NOT hand execution back unless you hit a real blocker that must be reported upstream.

## Execution and Persistence Contract

> Follow **Section B** (retrieval) and **Section C** (persistence) from `skills/_shared/content-phase-common.md`.

The content workflow uses **hybrid persistence by default** (engram + files). However, the init phase itself only persists to engram (config does not need a file output).

**Save config**:
```
mem_save(
  title: "content-init/{project-name}",
  topic_key: "content-init/{project-name}",
  type: "config",
  project: "{project-name}",
  content: "{collected config markdown}"
)
```
`topic_key` enables upserts — re-running init updates the existing config, not duplicates.

## What to Do

### Step 1: Load Skills

Follow **Section A** from `skills/_shared/content-phase-common.md`.

### Step 2: Check for Existing Config

Before starting, check if a content-init config already exists:

```
mem_search(query: "content-init/{project}", project: "{project}")
```

If found:
- Load it with `mem_get_observation(id)`
- Detect schema version: check for `schema_version: "3.0"` (V3), `creator_core` without `schema_version` (V2), or `creator_profile` (V1.1)
- Present the existing config and its version to the user:
  ```
  Encontré una configuración existente (schema v{version}).
  ¿Querés actualizarla, migrarla a V3, o mantenerla como está?
  ```
- If keep → return success with existing config
- If update → proceed to Step 3 (pre-fill values from existing config)
- If migrate to V3 → guide through adding V3 sections (format_type, formats in recipes, format_fitness, defaults.active_formats); see migration path below

### Step 3: Collect Repository Paths

Ask the user for the repository paths to scan:

```
¿Qué repositorios querés escanear para generar contenido?
Ingresá las rutas absolutas separadas por coma.

Ejemplo: /home/lab/projects/my-api, /home/lab/projects/my-frontend
```

### Step 4: Validate Repository Paths

For each path provided:
1. Check the path exists: `ls {path}`
2. Check it's a git repo: `git -C {path} rev-parse --is-inside-work-tree`
3. Collect results:

```
Validation:
├── /home/lab/projects/my-api       ✅ Git repo
├── /home/lab/projects/my-frontend  ✅ Git repo
└── /home/lab/projects/notes        ❌ Not a git repo (skipped)
```

If ANY path fails validation:
- Report which paths failed and why
- Ask the user to confirm continuing with valid paths only
- If ALL paths fail → status: `blocked`, explain why

### Step 5: Collect Output Directory

First, resolve the workspace root:
```bash
git rev-parse --show-toplevel
```

Ask the user for the output directory:

```
¿Dónde querés guardar los borradores y posts?
Default: ./output  (relativo al workspace root — se guarda como ruta absoluta)

Presioná Enter para usar el default, o ingresá una ruta personalizada.
```

Resolve to absolute path before saving:
- If the user accepts the default: `output_dir = {workspace_root}/output`
- If the user provides a relative path: resolve it against `{workspace_root}`
- If the user provides an absolute path: use it as-is
- Create the directory if it doesn't exist (`mkdir -p`)
- Always save the **resolved absolute path** to engram — never the relative form
- Confirm the resolved absolute path back to the user

### Step 6: Collect Creator Core (V2)

Present the creator core and ask for confirmation. The creator core is the permanent identity — shared by all modes and recipes.

```
Este es tu Creator Core — la identidad permanente del creador. Revisalo y confirmá:

--- IDENTIDAD ---
  voice: "directa, honesta, con criterio; sin hype ni humo"
  language: "español rioplatense — voseo natural, términos técnicos en inglés"
  niche: "desarrollo fullstack con criterio operativo"
  stack: ["TypeScript/Node", "React", "arquitectura", "IA aplicada"]
  positioning: "constructor en proceso — comparte aprendizajes reales mientras construye"
  identity_note: "muestra potencial e ingenio, no autoridad de experto"
  audience_goal: "que el lector vea criterio real, no humo — y se sienta identificado"

--- OBJETIVOS ---
  goals:
    - "visibilidad"
    - "comunidad"
    - "motivación para seguir construyendo en público"

--- LO QUE NO HACEMOS ---
  anti_patterns: ["hype", "humo", "clickbait"]
  avoid_explicitly:
    - "sonar como experto sin contexto real"
    - "debates estériles"
    - "hype y buzzwords sin sustancia"

¿Confirmás el Creator Core? (sí/editar)
```

If the user wants to edit:
- Accept modifications field by field
- `voice` and `niche` are required — cannot be empty
- `anti_patterns` must be a non-empty list
- All other fields are optional but strongly encouraged

### Step 7: Collect Content Modes (V2)

Present the default content modes and ask which to keep/customize:

```
Content Modes — presets que controlan el tono y estructura de los posts.

Modos predefinidos (podés personalizar o agregar más):

  default:
    opening_strategy: "empezar desde el problema — no desde la solución"
    variant_strategies: ["problema → proceso → aprendizaje", ...]
    preferred_length: "medium"

  educational:
    tone_override: "reflexivo, didáctico"
    opening_strategy: "empezar desde el problema o el error"
    preferred_length: "medium"

  story:
    tone_override: "personal, vulnerable"
    opening_strategy: "empezar desde la frustración o duda"
    preferred_length: "long"

  quick-take:
    tone_override: "directo, opinativo"
    opening_strategy: "empezar con la afirmación principal"
    preferred_length: "short"

¿Aceptás estos modos? ¿Querés personalizar alguno o agregar un modo propio? (sí/editar)
```

If the user accepts, use the built-in defaults shown. If they want to edit, accept changes per mode.

### Step 8: Collect Platform Profiles (V3)

Present the platform profiles and ask for confirmation:

```
Platform Profiles — reglas de formato por plataforma:

  linkedin:
    enabled: true
    format_type: post
    char_range: [800, 1300]
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: "pregunta abierta o invitación a compartir experiencia"
    formatting_notes: "párrafos cortos, no markdown headers"

  linkedin-short:
    enabled: true
    format_type: post
    base: "linkedin"
    char_range: [400, 800]
    hashtag_count: [2, 4]
    cta_style: "invitación breve — una línea"

  linkedin-carousel:
    enabled: true
    format_type: carousel
    slides_range: [5, 10]
    words_per_slide_max: 30
    caption_char_range: [200, 500]
    hashtag_count: [3, 5]
    emoji_max: 2
    cta_style: "CTA en slide final + pregunta en caption"
    formatting_notes: "una idea por slide; headline 5-8 palabras; bullets de 2-3 palabras"

  linkedin-article:
    enabled: true
    format_type: article
    title_max_chars: 150
    char_range: [1500, 8000]
    sections_range: [3, 6]
    hashtag_count: [3, 5]
    emoji_max: 0
    cta_style: "conclusión con pregunta o invitación a comentar"
    formatting_notes: "usar H2 para secciones principales; listas numeradas donde aplique"

  linkedin-post-series:
    enabled: true
    format_type: series
    series_length: 4
    series_length_range: [2, 7]
    char_range: [800, 1300]
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: "cada post tiene CTA propio; el último hace link-back a post-1"
    formatting_notes: "párrafos cortos; cada post funciona solo Y como parte de la serie; posts 2+ pueden referenciar al anterior"

¿Confirmás las plataformas? (sí/editar — también podés agregar twitter, threads, etc.)
```

### Step 9: Collect Content Recipes (V3)

Present the starter recipes:

```
Content Recipes — bundles de producción. Cada recipe combina un modo,
plataformas, formatos, ángulos y restricciones en un preset activable con --recipe.

Recipes predefinidas:

  technical-depth: post técnico profundo (modo: educational, 3 variantes, formats: post + carousel)
  quick-take: opinión breve (modo: quick-take, 2 variantes, linkedin-short, formats: post only)
  personal-story: narrativa personal (modo: story, 3 variantes, formats: post + article)
  deep-dive: artículo profundo de LinkedIn (modo: educational, 3 variantes, formats: article + post)

¿Aceptás estas recipes? ¿Querés personalizar alguna o agregar una propia? (sí/editar)
```

If the user accepts, use the built-in defaults. If they want to edit or add, collect the recipe fields.

### Step 10: Collect Defaults

Set these defaults (do NOT ask the user — these are sensible defaults):

```yaml
defaults:
  scan_window: "1 week"
  cycle_naming: "YYYY-MM-DD"
  drafts_per_idea: 2-3
  execution_mode: "interactive"
  active_formats: ["linkedin-post"]
```

### Step 10b: Collect Visual Identity (optional — V4)

Offer the user an optional visual identity configuration. This enables the `content-image` phase to generate brand-consistent image prompts.

```
¿Querés configurar una identidad visual para generar prompts de imágenes consistentes?
Esta configuración es opcional. Si la saltás, el sistema usará un estilo neutro/profesional por defecto.

(sí/skip)
```

**If the user says skip/no**: Do NOT collect any visual_identity fields. Do NOT change the schema version. Proceed to Step 11.

**If the user says yes**: Collect the following fields interactively:

```
Identidad Visual — estos datos se usarán para generar prompts de imagen coherentes con tu marca:

1. Estilo visual (elegí uno):
   flat-illustration | photo-realistic | 3D-render | typographic | abstract
   > 

2. Mood / tono emocional (ej: "técnico, cercano, energía builder"):
   > 

3. Color primario (hex o descriptivo, ej: "#1A73E8" o "azul profundo"):
   > 

4. Color secundario (opcional):
   > 

5. Color de acento (opcional):
   > 

6. Foco de contenido — qué aparece en las imágenes (ej: "código, personas, diagramas"):
   > 

7. Elementos a evitar (lista separada por coma, ej: "fotos de stock, apretón de manos corporativo"):
   > 

8. ¿Usás tipografía/texto en las imágenes? (sí/no):
   > 

9. [Solo si respondiste sí arriba] Mood de la tipografía (ej: "bold sans-serif, confiado"):
   > 
```

**Field validation**:
- `style` is required — ask again if empty
- `mood` is required — ask again if empty
- `typography_in_images: false` if user says no; `font_mood` is only collected when `typography_in_images: true`
- All other fields are optional — accept empty string or "-" as "not set"

### Step 11: Persist Config to Engram

Assemble the full config and persist. **Schema version logic**:
- If `visual_identity` was collected in Step 10b → use `schema_version: "4.0"` and include the `visual_identity` block
- If Step 10b was skipped → use `schema_version: "3.0"` (unchanged from V3)

```
mem_save(
  title: "content-init/{project-name}",
  topic_key: "content-init/{project-name}",
  type: "config",
  project: "{project-name}",
  content: "
## Content Workflow Config

**Project**: {project-name}
**Initialized**: {date}
**Schema version**: {3.0 or 4.0}

### Repositories
{for each valid repo:}
- `{path}` — {repo name}

### Output Directory
- `{resolved absolute path}`

### Defaults
\`\`\`yaml
defaults:
  scan_window: \"1 week\"
  cycle_naming: \"YYYY-MM-DD\"
  drafts_per_idea: 2-3
  execution_mode: \"interactive\"
  active_formats: [\"linkedin-post\"]
\`\`\`

### Creator Core
\`\`\`yaml
creator_core:
  voice: \"{voice}\"
  language: \"{language}\"
  niche: \"{niche}\"
  stack: {stack list}
  anti_patterns: {anti_patterns list}
  avoid_explicitly: {avoid_explicitly list}
  positioning: \"{positioning}\"
  identity_note: \"{identity_note}\"
  audience_goal: \"{audience_goal}\"
  goals: {goals list}
\`\`\`

### Content Modes
\`\`\`yaml
content_modes:
  default:
    opening_strategy: \"{opening_strategy}\"
    variant_strategies: {variant_strategies list}
    preferred_length: \"medium\"
  educational:
    description: \"Comparte aprendizajes técnicos con profundidad\"
    opening_strategy: \"empezar desde el problema o el error\"
    tone_override: \"más reflexivo, didáctico\"
    variant_strategies:
      - \"problema → proceso → aprendizaje\"
      - \"error → diagnóstico → solución → reflexión\"
      - \"pregunta honesta → exploración → conclusión\"
    preferred_length: \"medium\"
  story:
    description: \"Narrativa personal sobre el proceso de construcción\"
    opening_strategy: \"empezar desde el momento de frustración o duda\"
    tone_override: \"más personal, vulnerable\"
    variant_strategies:
      - \"situación → complicación → resolución\"
      - \"antes → momento de quiebre → después\"
      - \"expectativa → realidad → aprendizaje\"
    preferred_length: \"long\"
  quick-take:
    description: \"Opinión o insight breve y directo\"
    opening_strategy: \"empezar con la afirmación principal — sin rodeos\"
    tone_override: \"más directo, opinativo\"
    variant_strategies:
      - \"afirmación → por qué → implicación\"
      - \"mito común → realidad → takeaway\"
    preferred_length: \"short\"
\`\`\`

### Platform Profiles
\`\`\`yaml
platform_profiles:
  linkedin:
    enabled: true
    format_type: post
    char_range: [{char_min}, {char_max}]
    hashtag_count: [{hashtag_min}, {hashtag_max}]
    emoji_max: {emoji_max}
    cta_style: \"{cta_style}\"
    formatting_notes: \"párrafos cortos, espaciado generoso, no usar markdown headers\"
  linkedin-short:
    enabled: true
    format_type: post
    base: \"linkedin\"
    char_range: [400, 800]
    hashtag_count: [2, 4]
    cta_style: \"invitación breve — una línea\"
  linkedin-carousel:
    enabled: true
    format_type: carousel
    slides_range: [5, 10]
    words_per_slide_max: 30
    caption_char_range: [200, 500]
    hashtag_count: [3, 5]
    emoji_max: 2
    cta_style: \"CTA en slide final + pregunta en caption\"
    formatting_notes: \"una idea por slide; headline 5-8 palabras; bullets de 2-3 palabras\"
  linkedin-article:
    enabled: true
    format_type: article
    title_max_chars: 150
    char_range: [1500, 8000]
    sections_range: [3, 6]
    hashtag_count: [3, 5]
    emoji_max: 0
    cta_style: \"conclusión con pregunta o invitación a comentar\"
    formatting_notes: \"usar H2 para secciones principales; listas numeradas donde aplique\"
  linkedin-post-series:
    enabled: true
    format_type: series
    series_length: 4
    series_length_range: [2, 7]
    char_range: [800, 1300]
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: \"cada post tiene CTA propio; el último hace link-back a post-1\"
    formatting_notes: \"párrafos cortos; cada post funciona solo Y como parte de la serie; posts 2+ pueden referenciar al anterior\"
\`\`\`

### Content Recipes
\`\`\`yaml
content_recipes:
  technical-depth:
    description: \"Post técnico profundo para audiencias de desarrollo\"
    mode: \"educational\"
    platforms: [\"linkedin\"]
    formats: [\"linkedin-post\", \"linkedin-carousel\"]
    angles:
      - \"lección-aprendida\"
      - \"decision-de-arquitectura\"
      - \"patron-descubierto\"
    variant_count: 3
    min_supporting_details: \"medium\"
    extra_constraints:
      - \"incluir al menos 1 referencia técnica concreta (archivo, función, patrón)\"
      - \"explicar el razonamiento detrás de la decisión, no solo el resultado\"
  quick-take:
    description: \"Opinión breve y directa — bajo esfuerzo, alta frecuencia\"
    mode: \"quick-take\"
    platforms: [\"linkedin-short\"]
    formats: [\"linkedin-post\"]
    angles:
      - \"lección-aprendida\"
      - \"mejora-dx\"
    variant_count: 2
    min_supporting_details: \"low\"
    extra_constraints:
      - \"máximo 2 párrafos en el cuerpo\"
  personal-story:
    description: \"Historia personal del proceso de construcción\"
    mode: \"story\"
    platforms: [\"linkedin\"]
    formats: [\"linkedin-post\", \"linkedin-article\"]
    angles:
      - \"antes-despues\"
      - \"error-que-me-enseno\"
      - \"lección-aprendida\"
    variant_count: 3
    min_supporting_details: \"high\"
    extra_constraints:
      - \"incluir un momento de vulnerabilidad o duda real\"
      - \"no terminar con una solución perfecta — mostrar el proceso\"
  deep-dive:
    description: \"Artículo profundo de LinkedIn\"
    mode: \"educational\"
    platforms: [\"linkedin-article\"]
    formats: [\"linkedin-article\", \"linkedin-post\"]
    angles:
      - \"decision-de-arquitectura\"
      - \"patron-descubierto\"
      - \"leccion-aprendida\"
    variant_count: 3
    min_supporting_details: \"high\"
    extra_constraints:
      - \"mínimo 3 secciones con H2\"
      - \"incluir referencias técnicas concretas en cada sección\"
      - \"conclusión con reflexión transferible\"
\`\`\`

### Format Fitness
\`\`\`yaml
format_fitness:
  linkedin-carousel:
    min_discrete_points: 3
    min_content_potential: medium
    preferred_angles:
      - \"antes-despues\"
      - \"patron-descubierto\"
      - \"decision-de-arquitectura\"
  linkedin-article:
    min_supporting_details: high
    min_content_potential: high
    preferred_angles:
      - \"decision-de-arquitectura\"
      - \"leccion-aprendida\"
      - \"patron-descubierto\"
  linkedin-post:
    min_content_potential: low
  linkedin-post-series:
    min_sequential_phases: 2
    min_content_potential: medium
    preferred_angles:
      - \"antes-despues\"
      - \"patron-descubierto\"
      - \"error-que-me-enseno\"
\`\`\`

{IF visual_identity collected in Step 10b:}
### Visual Identity
\`\`\`yaml
visual_identity:
  style: \"{style}\"
  mood: \"{mood}\"
  primary_color: \"{primary_color}\"
  secondary_color: \"{secondary_color}\"
  accent_color: \"{accent_color}\"
  content_focus: \"{content_focus}\"
  avoid_elements: {avoid_elements list}
  typography_in_images: {true|false}
  font_mood: \"{font_mood}\"  # only when typography_in_images: true
\`\`\`
{END IF}
"
)
```

> **V3 compatibility**: Existing V3 configs without `visual_identity` remain fully valid. The `content-image` phase uses neutral/professional defaults when `visual_identity` is absent — it is NEVER an error. Re-running init with visual identity collection upgrades the config to V4 automatically.

### Step 12: Return Summary

Return a structured summary:

```markdown
## Content Workflow Initialized

**Project**: {project name}
**Schema version**: {3.0 | 4.0}
**Persistence**: hybrid (engram + files)

### Repositories Configured
| Repository | Path | Status |
|------------|------|--------|
| {repo-name} | `{path}` | ✅ Valid |
| {repo-name} | `{path}` | ❌ Skipped (reason) |

### Output Directory
- `{resolved path}`

### Creator Core
- **Voice**: {voice}
- **Language**: {language}
- **Niche**: {niche}
- **Stack**: {stack}
- **Positioning**: {positioning}
- **Goals**: {goals}

### Content Modes
- **Configured**: default, educational, story, quick-take {+ any custom}

### Platform Profiles
- **LinkedIn**: {char_min}-{char_max} chars, {hashtag_min}-{hashtag_max} hashtags (format_type: post)
- **LinkedIn Short**: 400-800 chars (format_type: post)
- **LinkedIn Carousel**: 5-10 slides, caption 200-500 chars (format_type: carousel)
- **LinkedIn Article**: 1500-8000 chars, 3-6 sections (format_type: article)
- **LinkedIn Post Series**: 800-1300 chars/post, 2-7 posts per series (format_type: series)

### Content Recipes
- **technical-depth**: mode=educational, 3 variants, formats=[linkedin-post, linkedin-carousel]
- **quick-take**: mode=quick-take, 2 variants, formats=[linkedin-post]
- **personal-story**: mode=story, 3 variants, formats=[linkedin-post, linkedin-article]
- **deep-dive**: mode=educational, 3 variants, formats=[linkedin-article, linkedin-post]
{+ any custom recipes}

### Format Fitness Thresholds
- **linkedin-carousel**: min 3 discrete points, medium content potential
- **linkedin-article**: high supporting details, high content potential
- **linkedin-post**: always available (low minimum)
- **linkedin-post-series**: min 2 sequential phases, medium content potential (NEVER a fallback — requires explicit activation)

### Defaults
- **active_formats**: [linkedin-post]

### Visual Identity
{IF visual_identity collected:}
- **Style**: {style}
- **Mood**: {mood}
- **Primary color**: {primary_color}
- **Typography in images**: {yes/no}
- **Schema version bumped to**: 4.0
{ELSE:}
- Not configured — image generation will use neutral/professional fallback
- Schema version: 3.0 (unchanged)

### Config Saved
- **Engram ID**: #{observation-id}
- **Topic key**: content-init/{project-name}

### Next Steps
Ready for content workflow. Start a cycle with `/content-new` or run the orchestrator.

Example usages:
- `/content-new` — interactive cycle with defaults
- `/content-new --recipe technical-depth` — in-depth technical post + carousel
- `/content-new --recipe quick-take --auto` — fast automated quick post
- `/content-new --recipe deep-dive` — full LinkedIn article
- `/content-new --mode story --window 2w` — story mode, 2-week scan
- `/content-image {cycle}` — generate visual briefs for published posts

Use `/content-profile` at any time to adjust any section without re-running full init.
The typical flow: scan → ideate → draft (parallel per format) → publish → (optional) content-image.
```

### Return Envelope

Per **Section D** from `skills/_shared/content-phase-common.md`:

```markdown
**Status**: success
**Summary**: Content workflow initialized for `{project}` (schema v{3.0|4.0}). Configured {N} repos, creator core, 4 content modes, {M} platform profiles ({M} formats), {R} recipes, format_fitness thresholds{, visual identity (V4)} output at `{output-dir}`.
**Artifacts**: Engram `content-init/{project}`
**Next**: content-scan (when ready to start a cycle)
**Risks**: {any skipped repos or profile concerns, or "None"}
**Skill Resolution**: {how skills were resolved}
```

## V2 → V3 Migration Path

If the user has an existing V2 config and wants to upgrade to V3:

1. Load the existing V2 config
2. Add V3 fields to `platform_profiles`:
   - Add `format_type: post` to `linkedin` and `linkedin-short`
   - Add `linkedin-carousel` and `linkedin-article` platform profiles
3. Add `formats` to existing recipes:
   - `technical-depth` → `formats: ["linkedin-post", "linkedin-carousel"]`
   - `quick-take` → `formats: ["linkedin-post"]`
   - `personal-story` → `formats: ["linkedin-post", "linkedin-article"]`
4. Add the new `deep-dive` recipe
5. Add `format_fitness` section (thresholds for carousel, article, post)
6. Add `defaults.active_formats: ["linkedin-post"]`
7. Update schema version to `3.0`
8. Save with same `topic_key: "content-init/{project}"` → overwrites V2 config

## V1.1 Migration Path

If the user has an existing V1.1 config and wants to upgrade:

1. Load the existing V1.1 config
2. Map `creator_profile` fields to `creator_core`:
   - Direct mappings: voice, language, niche, stack, anti_patterns, avoid_explicitly, positioning, identity_note, audience_goal, goals
   - `opening_strategy` → `content_modes.default.opening_strategy`
   - `variant_strategies` → `content_modes.default.variant_strategies`
   - `content_angles` → used as default angles in recipes
3. Map `platforms.linkedin` → `platform_profiles.linkedin`
4. Add new V2 sections: content_modes (full set), platform_profiles (linkedin-short), content_recipes (built-ins)
5. KEEP the V1.1 `creator_profile` and `platforms` sections as fallback (do NOT delete them)
6. Update schema version to `2.0`

## Rules

- ALWAYS validate repo paths — never trust user input blindly
- ALWAYS present the creator core for confirmation — it is the voice of ALL generated content
- NEVER modify the creator core without explicit user approval
- If re-running init, ALWAYS show existing config first and ask before overwriting
- Creator core fields `voice` and `niche` are REQUIRED — cannot be empty
- `anti_patterns` must be a non-empty list
- All other creator core fields are optional but improve output quality
- Content modes, platform profiles, and recipes are optional but STRONGLY recommended — explain what they unlock when user skips them
- Schema version MUST be saved as `3.0` when V3 sections are collected WITHOUT visual identity
- Schema version MUST be saved as `4.0` when `visual_identity` is collected — ONLY then
- `visual_identity` collection is OPTIONAL — user can skip it; this NEVER blocks init
- V3 configs without `visual_identity` are FULLY VALID — do NOT require migration to V4
- V1.1 migration MUST preserve the existing `creator_profile` and `platforms` sections as fallbacks
- The output directory MUST be an absolute path after resolution
- NEVER behave like the orchestrator — execute directly and return results
- Return a structured envelope with: `status`, `executive_summary`, `artifacts`, `next_recommended`, and `risks`
