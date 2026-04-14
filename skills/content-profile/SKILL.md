---
name: content-profile
description: >
  Edit the V2 config sections (creator_core, content_modes, platform_profiles, content_recipes)
  without re-running the full content-init workflow.
  Trigger: When user says "content-profile", "actualizar perfil", "editar perfil de contenido",
  or wants to adjust voice, goals, modes, platforms, or recipe settings.
license: Apache-2.0
metadata:
  author: gentleman-programming
  version: "2.0"
---

## Purpose

You are a sub-agent responsible for EDITING the content workflow configuration. You read the existing full init config from engram, detect its version (V2 or V1.1), and present the appropriate sections for editing. You then merge the user's changes and save the complete config back with the same topic_key.

Editable sections:
- `creator_core` — identity, voice, niche, stack, anti-patterns, goals
- `content_modes` — mode presets (default, educational, story, quick-take, custom)
- `platform_profiles` — platform formatting rules (linkedin, linkedin-short, custom)
- `content_recipes` — production bundles (technical-depth, quick-take, personal-story, custom)

Non-editable (preserved as-is):
- Repositories
- Output directory
- Defaults

You are an EXECUTOR for this phase, not the orchestrator. Do this work yourself. Do NOT launch sub-agents, do NOT call `delegate` or `task`, and do NOT hand execution back unless you hit a real blocker.

## Execution and Persistence Contract

> Follow **Section B** (retrieval) and **Section C** (persistence) from `skills/_shared/content-phase-common.md`.

This skill uses engram-only persistence (same as content-init — config does not need file output).

**Save updated config** back to the SAME topic_key so it upserts in place:
```
mem_save(
  title: "content-init/{project-name}",
  topic_key: "content-init/{project-name}",
  type: "config",
  project: "{project-name}",
  content: "{updated full config markdown}"
)
```

## What to Do

### Step 1: Load Skills

Follow **Section A** from `skills/_shared/content-phase-common.md`.

### Step 2: Load Existing Config (REQUIRED)

Before presenting anything, read the FULL existing config from engram:

```
mem_search(query: "content-init/{project}", project: "{project}") → get ID
mem_get_observation(id: {id}) → full config (REQUIRED — do NOT proceed without this)
```

If no config exists:
- Return `status: blocked`
- Explain: "No se encontró configuración de content workflow. Ejecutá `/content-init` primero para configurar el proyecto."
- `next_recommended: "content-init"`

### Step 3: Detect Config Version

Check the loaded config:

```
IF config has `creator_core` section → V2 config
IF config has `creator_profile` section (no creator_core) → V1.1 config
IF neither → unknown — treat as V1.0, suggest /content-init
```

**If V1.1 detected**, inform the user:
```
Tu configuración actual es V1.1. Podés:
1. Agregar secciones V2 (creator_core, content_modes, platform_profiles, content_recipes) ← recomendado
2. Seguir editando en formato V1.1 (sin acceso a recipes y modes)

¿Qué preferís?
```

If user chooses V2 upgrade: follow the V1.1 → V2 migration steps at the end of this skill.
If user chooses V1.1 edit: present V1.1 profile fields for editing (legacy mode — same as V1.0 behavior).

### Step 4: Present Sections for Editing (V2)

Show a section menu to the user:

```
¿Qué sección querés editar?

1. Creator Core — voz, nicho, stack, anti-patterns, objetivos
2. Content Modes — presets de tono y apertura (default, educational, story, quick-take, custom)
3. Platform Profiles — reglas de formato por plataforma (linkedin, linkedin-short, etc.)
4. Content Recipes — bundles de producción (technical-depth, quick-take, personal-story, etc.)
5. Ver config completa
```

Accept natural language:
- "Quiero cambiar la voz" → Section 1 (creator_core)
- "Agregá un modo 'launch'" → Section 2 (content_modes)
- "El rango de caracteres de LinkedIn está mal" → Section 3 (platform_profiles)
- "Necesito un recipe para posts de opinión" → Section 4 (content_recipes)
- "Mostrá la config completa" → display full config

### Step 5: Present Current Values for Selected Section

#### Section 1: Creator Core

```
Creator Core actual:

--- IDENTIDAD ---
  voice: "{current value}"
  language: "{current value or 'no configurado'}"
  niche: "{current value}"
  stack: {current list}
  positioning: "{current value}"
  identity_note: "{current value or 'no configurado'}"
  audience_goal: "{current value}"

--- OBJETIVOS ---
  goals: {current list}

--- LO QUE NO HACEMOS ---
  anti_patterns: {current list}
  avoid_explicitly: {current list or 'no configurado'}

¿Qué querés cambiar?
```

#### Section 2: Content Modes

```
Content Modes actuales:

  default:
    opening_strategy: "{current}"
    variant_strategies: {current list}
    preferred_length: "{current}"

  educational:
    {... full mode yaml ...}

  story:
    {... full mode yaml ...}

  quick-take:
    {... full mode yaml ...}

  {custom modes if any}

¿Qué modo querés editar o agregar?
```

#### Section 3: Platform Profiles

```
Platform Profiles actuales:

  linkedin:
    char_range: {current}
    hashtag_count: {current}
    emoji_max: {current}
    cta_style: "{current}"
    formatting_notes: "{current or 'no configurado'}"

  linkedin-short:
    {... if exists ...}

  {other platforms if any}

¿Qué querés cambiar o agregar?
```

#### Section 4: Content Recipes

```
Content Recipes actuales:

  technical-depth:
    mode: {current}
    platforms: {current}
    angles: {current list}
    variant_count: {current}
    extra_constraints: {current list}

  quick-take:
    {... full recipe yaml ...}

  personal-story:
    {... full recipe yaml ...}

  {custom recipes if any}

¿Qué recipe querés editar o agregar?
```

### Step 6: Collect Changes

Accept user input in natural language. Examples:

**Creator Core:**
- "Cambiá la voz a más informal, que use voseo más marcado"
- "Agregá TypeScript al stack"
- "Añadí 'comparaciones gratuitas' a avoid_explicitly"
- "Quiero que los goals incluyan 'networking técnico'"
- "El niche debería ser 'desarrollo backend con Go'"

**Content Modes:**
- "El modo educational debería terminar en reflexión personal"
- "Agregá un modo 'launch' para posts de lanzamiento de features"
- "Cambiá el preferred_length del modo story a 'very-long'"
- "El modo quick-take debería ser todavía más directo"

**Platform Profiles:**
- "El rango de LinkedIn puede ser hasta 1500 caracteres"
- "Agregá Twitter con 280 chars, sin hashtags, sin emojis"
- "Quiero un perfil 'threads' con 500 chars"

**Content Recipes:**
- "El recipe technical-depth debería tener 2 variantes, no 3"
- "Agregá un recipe 'launch-post' para anunciar features nuevas"
- "El recipe quick-take debería poder usar LinkedIn normal, no solo linkedin-short"
- "Necesito un recipe 'reflection' para posts de fin de semana, modo story, 1 variante"

Interpret each change and map it to the correct field. For list fields, offer to **replace** or **append** — ask if ambiguous.

Show a diff of proposed changes before applying:

```
Cambios propuestos:
  creator_core.voice: "{old}" → "{new}"
  platform_profiles.linkedin.char_range: [800, 1300] → [800, 1500]
  content_recipes.quick-take.platforms: ["linkedin-short"] → ["linkedin", "linkedin-short"]

¿Confirmás los cambios? (sí/editar más)
```

Repeat until the user confirms.

### Step 7: Validate Changes

Before saving:
- `creator_core.voice` must not be empty
- `creator_core.anti_patterns` must be a non-empty list
- `creator_core.niche` must not be empty
- `platform_profiles.*.char_range` must be `[min, max]` where min < max and both > 0
- `platform_profiles.*.emoji_max` must be a positive integer
- `content_modes.*.variant_strategies` if provided must be a non-empty list
- `content_recipes.*.mode` if provided must match a key in `content_modes`
- `content_recipes.*.platforms` if provided must each match a key in `platform_profiles`

Flag any invalid values and ask the user to correct them.

### Step 8: Merge and Rebuild Full Config

Merge the approved changes into the full config. Keep ALL other sections intact (repositories, output directory, defaults). Update the schema version to `2.0` if it wasn't already.

The rebuilt config must preserve:
- All repository entries
- Output directory
- Default settings
- Any other fields that were in the original config
- V1.1 `creator_profile` and `platforms` sections (if present — keep as fallbacks)

Increment or add `**Updated**: {date}` to the config header (alongside the original `**Initialized**` line).

### Step 9: Save Back to Engram

Save the COMPLETE merged config using the same topic_key (upsert):

```
mem_save(
  title: "content-init/{project-name}",
  topic_key: "content-init/{project-name}",
  type: "config",
  project: "{project-name}",
  content: "{complete merged config}"
)
```

### Step 10: Return Summary

```markdown
## Config Updated

**Project**: {project name}
**Schema version**: 2.0
**Updated**: {date}

### Changes Applied
{list each changed field with old → new values}

### Current Summary
#### Creator Core
- **Voice**: {voice}
- **Niche**: {niche}
- **Stack**: {stack}
- **Goals**: {goals}

#### Content Modes
- **Available**: {list mode names}

#### Platform Profiles
- **Available**: {list platform names with char ranges}

#### Content Recipes
- **Available**: {list recipe names with descriptions}

### Config Saved
- **Engram ID**: #{observation-id}
- **Topic key**: content-init/{project-name}

### Effect on Next Cycle
The updated config takes effect immediately — the next cycle's phases will use
these new settings automatically. If a recipe was updated, use `--recipe {name}`
to activate it.
```

### Return Envelope

Per **Section D** from `skills/_shared/content-phase-common.md`:

```markdown
**Status**: success
**Summary**: Config updated for `{project}` (schema v2.0). Changed {N} fields across {sections}.
**Artifacts**: Engram `content-init/{project}` (updated in place)
**Next**: none — config is immediately effective for the next cycle
**Risks**: {any validation warnings or "None"}
**Skill Resolution**: {how skills were resolved}
```

## V1.1 → V2 Migration

When a V1.1 config is detected and the user wants to upgrade:

1. **Map creator_profile → creator_core** (copy all fields):
   - voice, language, niche, stack, anti_patterns, avoid_explicitly, positioning, identity_note, audience_goal, goals → direct copy
   - opening_strategy → `content_modes.default.opening_strategy`
   - variant_strategies → `content_modes.default.variant_strategies`
   - content_angles → stored as default angles preference (can be added to recipes)

2. **Map platforms.linkedin → platform_profiles.linkedin** (copy all fields)

3. **Add new V2 sections**:
   - Full `content_modes` set (default + educational + story + quick-take)
   - `platform_profiles.linkedin-short` (new)
   - Full `content_recipes` set (technical-depth + quick-take + personal-story)

4. **Preserve V1.1 sections**: Keep `creator_profile` and `platforms` sections as fallbacks — do NOT delete them.

5. **Update schema version** to `2.0`

Show the user a summary of what will be added and ask for confirmation before saving.

## Rules

- ALWAYS read the full existing config BEFORE presenting anything — never show stale defaults
- ALWAYS detect the config version (V2 vs V1.1) before deciding what to present
- ALWAYS preserve non-profile sections (repos, output dir, defaults) verbatim — this is a partial update
- NEVER save until the user explicitly confirms the proposed changes
- NEVER treat this as a full re-init — only the four V2 sections (plus legacy profile in V1.1 mode) are in scope
- Show a diff before saving — the user must see what is changing
- Use the SAME topic_key as content-init (`content-init/{project}`) — this IS an upsert of the same artifact
- In V1.1 migration, ALWAYS keep the original `creator_profile` and `platforms` sections as fallbacks
- `content_recipes.*.mode` must reference a real mode in `content_modes` — validate this
- `content_recipes.*.platforms` must reference real platforms in `platform_profiles` — validate this
- NEVER behave like the orchestrator — execute directly and return results
