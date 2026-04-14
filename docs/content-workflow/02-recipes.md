# Content Workflow V2 — Content Recipes

Recipes are the primary way to control what kind of content gets produced in a cycle. They bundle mode + platforms + angles + constraints into a named preset.

## Built-in Recipes

### `technical-depth`

For in-depth technical posts that showcase architecture decisions, bug fixes, or learned patterns.

```yaml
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
```

**When to use**: You merged a PR that involved an architecture decision, refactor, or interesting bug fix. You want a detailed post with full context and reasoning.

**Example activation**: `/content-new --recipe technical-depth`

---

### `quick-take`

For brief, opinionated posts with low effort. Good for tool wins, workflow improvements, or short insights.

```yaml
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
```

**When to use**: You have a small insight, a tool win, or a short observation that doesn't warrant a full post. Fast to produce, light on detail requirements.

**Example activation**: `/content-new --recipe quick-take`

---

### `personal-story`

For narrative posts about the building process — what went wrong, how it felt, what changed.

```yaml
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

**When to use**: You went through a meaningful struggle and want to write about the journey, not just the outcome. Best for larger refactors, migrations, or personal development moments.

**Example activation**: `/content-new --recipe personal-story`

---

## How Recipes Work

### What a Recipe Controls

| Property | Effect |
|----------|--------|
| `mode` | Activates a content mode (opening strategy, tone, variant strategies, length) |
| `platforms` | Sets the target platforms for formatting and metadata |
| `angles` | Preferred idea angles for the ideate phase |
| `variant_count` | How many variants to produce per idea in the draft phase |
| `min_supporting_details` | Minimum idea richness required before drafting (`low`, `medium`, `high`) |
| `extra_constraints` | Additional guardrails injected into draft phase |

### What a Recipe Does NOT Override

- `creator_core.voice` — the creator's voice is ALWAYS preserved
- `creator_core.anti_patterns` — anti-patterns are ALWAYS enforced
- `creator_core.avoid_explicitly` — hard guardrails are ALWAYS enforced
- `creator_core.niche` + `stack` — topic framing is always from core

### Resolution Precedence Within a Recipe

```
recipe.extra_constraints     ← highest priority for content constraints
  └── recipe.mode → content_modes[mode].variant_strategies
        └── content_modes[mode].opening_strategy
              └── content_modes[mode].tone_override merged with creator_core.voice
                    └── creator_core (base identity — never overridden)
```

---

## Adding Custom Recipes

You can add custom recipes via `/content-profile`. Example:

```yaml
content_recipes:
  launch-post:
    description: "Post para lanzar una nueva feature o proyecto"
    mode: "story"
    platforms: ["linkedin"]
    angles:
      - "antes-despues"
      - "decision-de-arquitectura"
    variant_count: 3
    min_supporting_details: "high"
    extra_constraints:
      - "mencionar el problema que resuelve la feature"
      - "incluir el estado antes (cómo era sin la feature) y el estado después"
      - "terminar con una invitación a probar o dar feedback"
```

---

## Recipes Without a Mode

If a recipe doesn't specify a `mode`, the `default` mode is used. This is valid for simple recipes that just want to pin angles and constraints without adjusting tone:

```yaml
content_recipes:
  devx-wins:
    description: "Mejoras de developer experience — tooling, CI, workflow"
    platforms: ["linkedin"]
    angles:
      - "mejora-dx"
    variant_count: 2
    min_supporting_details: "low"
```

---

## Content Modes Reference

Modes are defined in `content_modes` in the config. They adjust the *how* without changing the *who*.

| Mode | Opening Strategy | Tone Override | Length |
|------|-----------------|---------------|--------|
| `educational` | Desde el problema o el error | Reflexivo, didáctico | Medium |
| `story` | Desde la frustración o duda | Personal, vulnerable | Long |
| `quick-take` | Desde la afirmación principal | Directo, opinativo | Short |
| `default` | Desde el problema | Base voice (no override) | Medium |

### Length Guidelines (applied to platform char_range)

| Length | Effect on Platform |
|--------|-------------------|
| `short` | Prefers lower half of char_range (or uses `*-short` platform if available) |
| `medium` | Targets mid-range of char_range |
| `long` | Targets upper half of char_range |

These are soft preferences — the platform's `char_range` is still the hard limit.

---

## Variant Strategies by Mode

Variant strategies define the structural approach for each draft variant. When a recipe activates a mode, the mode's `variant_strategies` are used instead of the creator_core defaults.

### `educational` mode strategies
- **Variant A**: `problema → proceso → aprendizaje` — problem-first storytelling
- **Variant B**: `error → diagnóstico → solución → reflexión` — failure narrative
- **Variant C**: `pregunta honesta → exploración → conclusión` — intellectual journey

### `story` mode strategies
- **Variant A**: `situación → complicación → resolución` — classic three-act
- **Variant B**: `antes → momento de quiebre → después` — transformation arc
- **Variant C**: `expectativa → realidad → aprendizaje` — expectation vs. reality

### `quick-take` mode strategies
- **Variant A**: `afirmación → por qué → implicación` — direct take
- **Variant B**: `mito común → realidad → takeaway` — myth-busting

### `default` mode strategies (V1.1 fallback)
- **Variant A**: `problema -> proceso -> aprendizaje`
- **Variant B**: `insight -> ejemplo concreto -> takeaway`
- **Variant C**: `pregunta honesta -> contexto -> reflexión`
