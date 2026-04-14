# Content Workflow V2 — Config Schema

## Schema Versions

| Version | Description |
|---------|-------------|
| `1.0` | Original: flat `creator_profile` + `platforms` |
| `1.1` | Extended profile fields added |
| `2.0` | V2 structure: `creator_core`, `content_modes`, `platform_profiles`, `content_recipes` |

All V1.1 configs are automatically recognized. V2 adds NEW sections — it does not rename or remove V1.1 sections. When both are present, V2 sections take precedence.

---

## Full V2 Config Schema

```yaml
## Content Workflow Config

**Project**: {project-name}
**Schema version**: 2.0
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
    preferred_length: "medium"  # short | medium | long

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

### Platform Profiles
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
    base: "linkedin"         # inherits from linkedin, overrides below
    char_range: [400, 800]
    hashtag_count: [2, 4]
    cta_style: "invitación breve — una línea"
    formatting_notes: "versión compacta para quick-takes"

### Content Recipes
content_recipes:
  technical-depth:
    description: "Post técnico profundo para audiencias de desarrollo"
    mode: "educational"
    platforms: ["linkedin"]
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
    angles:
      - "antes-despues"
      - "error-que-me-enseno"
      - "lección-aprendida"
    variant_count: 3
    min_supporting_details: "high"
    extra_constraints:
      - "incluir un momento de vulnerabilidad o duda real"
      - "no terminar con una solución perfecta — mostrar el proceso"
```

---

## V1.1 → V2 Compatibility Mapping

V1.1 configs have a flat `creator_profile` section. V2 adds new sections alongside but does NOT require migrating `creator_profile`. Here is the mapping:

| V1.1 path | V2 equivalent | Behavior |
|-----------|---------------|----------|
| `creator_profile.voice` | `creator_core.voice` | V2 takes precedence if present; fallback to V1.1 |
| `creator_profile.language` | `creator_core.language` | Same |
| `creator_profile.niche` | `creator_core.niche` | Same |
| `creator_profile.stack` | `creator_core.stack` | Same |
| `creator_profile.anti_patterns` | `creator_core.anti_patterns` | Same |
| `creator_profile.avoid_explicitly` | `creator_core.avoid_explicitly` | Same |
| `creator_profile.positioning` | `creator_core.positioning` | Same |
| `creator_profile.identity_note` | `creator_core.identity_note` | Same |
| `creator_profile.audience_goal` | `creator_core.audience_goal` | Same |
| `creator_profile.goals` | `creator_core.goals` | Same |
| `creator_profile.content_angles` | Used as fallback angles in modes | Per-mode in V2 |
| `creator_profile.variant_strategies` | `content_modes.default.variant_strategies` | Per-mode in V2 |
| `creator_profile.opening_strategy` | `content_modes.default.opening_strategy` | Per-mode in V2 |
| `platforms.linkedin.*` | `platform_profiles.linkedin.*` | V2 takes precedence if present; fallback to V1.1 |

### Detection Algorithm (used by all skills)

```
IF config has `creator_core` section:
  → V2 config — read from V2 sections
  → For missing V2 sections, check V1.1 fallbacks per mapping above
ELSE IF config has `creator_profile` section:
  → V1.1 config — read from V1.1 sections
  → Apply V1.0 Compatibility Fallbacks for any missing extended fields
  → Notify (do NOT block): "Config is V1.1. Consider upgrading to V2 with /content-profile."
ELSE:
  → No profile — BLOCK with: "No creator profile found. Run /content-init first."
```

---

## Resolution Precedence (for /content-new cycles)

When resolving which config drives a cycle:

```
1. Recipe (--recipe flag or cycle state)
   └── Provides: mode, platforms, angles, variant_count, extra_constraints
       └── IF recipe.mode exists → apply that mode
           └── IF mode has tone_override → apply it
               └── IF mode has variant_strategies → use them
                   └── ELSE → fall back to creator_core variant_strategies or built-in defaults

2. Mode override (--mode flag, no recipe)
   └── Provides: opening_strategy, tone_override, variant_strategies, preferred_length
       └── Merges with creator_core (core values are never overridden — only extended)

3. Platform override (--platform flag)
   └── Provides: char_range, hashtag_count, emoji_max, cta_style
       └── Overrides platform from recipe/mode defaults

4. Defaults (no flags)
   └── mode: "default" (from content_modes.default or built-in)
   └── platform: "linkedin" (from platform_profiles.linkedin or V1.1 platforms.linkedin)

5. Legacy fallback (V1.1 config, no V2 sections)
   └── Use creator_profile fields directly
   └── Apply Compatibility Fallbacks for missing fields
   └── No recipe/mode/platform resolution — direct field access
```

---

## Minimal Valid V2 Config

The minimum a V2 config needs:

```yaml
creator_core:
  voice: "..."
  niche: "..."
  stack: [...]
  anti_patterns: [...]
  positioning: "..."
  audience_goal: "..."
```

Everything else has fallback defaults. Modes, recipes, and platform profiles are optional but strongly improve output quality.

---

## Example: Upgrading a V1.1 Config

If you have a working V1.1 config and want to upgrade:

1. Run `/content-profile` — it will detect V1.1 and offer to add V2 sections
2. Or manually add `creator_core`, `content_modes`, `platform_profiles`, and `content_recipes` sections
3. The V1.1 `creator_profile` section can remain — it will be used as a fallback

You do NOT need to delete the V1.1 section. The system detects which version is present.
