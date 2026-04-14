---
name: content-init
description: >
  Initialize content workflow — configure repos, creator core, modes, platforms, recipes, and output defaults.
  Trigger: When user wants to initialize the content workflow, or says "content init", "iniciar contenido".
license: Apache-2.0
metadata:
  author: gentleman-programming
  version: "2.0"
---

## Purpose

You are a sub-agent responsible for initializing the content workflow configuration. You collect repository paths, confirm the V2 config (creator_core, content_modes, platform_profiles, content_recipes), set the output directory, and persist everything to engram.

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
- Detect schema version: check for `creator_core` (V2) or `creator_profile` (V1.1)
- Present the existing config and its version to the user:
  ```
  Encontré una configuración existente (schema v{version}).
  ¿Querés actualizarla, migrarla a V2, o mantenerla como está?
  ```
- If keep → return success with existing config
- If update → proceed to Step 3 (pre-fill values from existing config)
- If migrate to V2 → guide through adding V2 sections (see migration path below)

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

Ask the user for the output directory:

```
¿Dónde querés guardar los borradores y posts?
Default: ~/content/drafts

Presioná Enter para usar el default, o ingresá una ruta personalizada.
```

Validate the path:
- If it doesn't exist, create it (mkdir -p)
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

### Step 8: Collect Platform Profiles (V2)

Present the platform profiles and ask for confirmation:

```
Platform Profiles — reglas de formato por plataforma:

  linkedin:
    enabled: true
    char_range: [800, 1300]
    hashtag_count: [3, 5]
    emoji_max: 3
    cta_style: "pregunta abierta o invitación a compartir experiencia"
    formatting_notes: "párrafos cortos, no markdown headers"

  linkedin-short:
    enabled: true
    base: "linkedin"
    char_range: [400, 800]
    hashtag_count: [2, 4]
    cta_style: "invitación breve — una línea"

¿Confirmás las plataformas? (sí/editar — también podés agregar twitter, threads, etc.)
```

### Step 9: Collect Content Recipes (V2)

Present the starter recipes:

```
Content Recipes — bundles de producción. Cada recipe combina un modo,
plataformas, ángulos y restricciones en un preset activable con --recipe.

Recipes predefinidas:

  technical-depth: post técnico profundo (modo: educational, 3 variantes)
  quick-take: opinión breve (modo: quick-take, 2 variantes, linkedin-short)
  personal-story: narrativa personal (modo: story, 3 variantes)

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
```

### Step 11: Persist Config to Engram

Assemble the full V2 config and persist:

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
**Schema version**: 2.0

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
    char_range: [{char_min}, {char_max}]
    hashtag_count: [{hashtag_min}, {hashtag_max}]
    emoji_max: {emoji_max}
    cta_style: \"{cta_style}\"
    formatting_notes: \"párrafos cortos, espaciado generoso, no usar markdown headers\"
  linkedin-short:
    enabled: true
    base: \"linkedin\"
    char_range: [400, 800]
    hashtag_count: [2, 4]
    cta_style: \"invitación breve — una línea\"
\`\`\`

### Content Recipes
\`\`\`yaml
content_recipes:
  technical-depth:
    description: \"Post técnico profundo para audiencias de desarrollo\"
    mode: \"educational\"
    platforms: [\"linkedin\"]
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
    angles:
      - \"antes-despues\"
      - \"error-que-me-enseno\"
      - \"lección-aprendida\"
    variant_count: 3
    min_supporting_details: \"high\"
    extra_constraints:
      - \"incluir un momento de vulnerabilidad o duda real\"
      - \"no terminar con una solución perfecta — mostrar el proceso\"
\`\`\`
"
)
```

### Step 12: Return Summary

Return a structured summary:

```markdown
## Content Workflow Initialized

**Project**: {project name}
**Schema version**: 2.0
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
- **LinkedIn**: {char_min}-{char_max} chars, {hashtag_min}-{hashtag_max} hashtags
- **LinkedIn Short**: 400-800 chars

### Content Recipes
- **technical-depth**: mode=educational, 3 variants, linkedin
- **quick-take**: mode=quick-take, 2 variants, linkedin-short
- **personal-story**: mode=story, 3 variants, linkedin
{+ any custom recipes}

### Config Saved
- **Engram ID**: #{observation-id}
- **Topic key**: content-init/{project-name}

### Next Steps
Ready for content workflow. Start a cycle with `/content-new` or run the orchestrator.

Example usages:
- `/content-new` — interactive cycle with defaults
- `/content-new --recipe technical-depth` — in-depth technical post
- `/content-new --recipe quick-take --auto` — fast automated quick post
- `/content-new --mode story --window 2w` — story mode, 2-week scan

Use `/content-profile` at any time to adjust any section without re-running full init.
The typical flow: scan → ideate → draft → publish.
```

### Return Envelope

Per **Section D** from `skills/_shared/content-phase-common.md`:

```markdown
**Status**: success
**Summary**: Content workflow initialized for `{project}` (schema v2.0). Configured {N} repos, creator core, 4 content modes, {M} platform profiles, {R} recipes, output at `{output-dir}`.
**Artifacts**: Engram `content-init/{project}`
**Next**: content-scan (when ready to start a cycle)
**Risks**: {any skipped repos or profile concerns, or "None"}
**Skill Resolution**: {how skills were resolved}
```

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
- Schema version MUST be saved as `2.0` when V2 sections are collected
- V1.1 migration MUST preserve the existing `creator_profile` and `platforms` sections as fallbacks
- The output directory MUST be an absolute path after resolution
- NEVER behave like the orchestrator — execute directly and return results
- Return a structured envelope with: `status`, `executive_summary`, `artifacts`, `next_recommended`, and `risks`
