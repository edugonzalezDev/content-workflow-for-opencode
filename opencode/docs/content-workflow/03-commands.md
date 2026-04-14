# Content Workflow V4 — Commands Reference

## Command List

| Command | Agent | Description |
|---------|-------|-------------|
| `/content-init` | sub-agent | One-time setup: repos, creator core, modes, platforms, recipes, format_fitness, visual_identity (V4) |
| `/content-profile` | sub-agent | Edit any V4 config section (creator_core, modes, platforms, recipes, format_fitness) |
| `/content-new [cycle]` | orchestrator | Start a new cycle (scan → ideate → draft matrix → publish) |
| `/content-continue [cycle]` | orchestrator | Resume next pending phase |
| `/content-ff [cycle]` | orchestrator | Run all remaining phases without pausing |
| `/content-image [cycle]` | orchestrator → sub-agent | Generate visual briefs and AI image prompts for published posts |

---

## `/content-init`

**When to use**: First time using the content workflow on a project, or to re-configure from scratch.

**What it does**:
1. Collects repository paths to scan
2. Collects `creator_core` (voice, niche, stack, anti-patterns, goals, etc.)
3. Collects `content_modes` (default + optional named modes)
4. Collects `platform_profiles` (LinkedIn post, short, carousel, article, series)
5. Collects `content_recipes` (starter recipes provided: technical-depth, quick-take, personal-story, deep-dive)
6. Collects `format_fitness` (per-format minimum quality thresholds)
7. **V4**: Optionally collects `visual_identity` (brand style for image brief generation)
8. Validates paths and saves to engram under `content-init/{project}` (schema_version: 4.0)

**Persistence**: Engram only (topic_key: `content-init/{project}`)

**Schema version output**:
- V4 (4.0): if visual_identity was collected
- V3 (3.0): if visual_identity was skipped (still valid — image phase uses neutral defaults)

**Example**:
```
/content-init
```

**Re-running init**: If a config already exists, init will show it and ask whether to update, migrate to V4, or keep it. Use `/content-profile` for targeted edits.

---

## `/content-profile`

**When to use**: To edit any part of the V4 config without re-running the full init.

**What it does**:
- Reads the existing full config
- Presents sections for editing based on what you want to change
- Supports editing: `creator_core`, `content_modes`, `platform_profiles`, `content_recipes`, `format_fitness`, `visual_identity`
- Preserves: repos, output directory, defaults
- Saves back as an upsert to the same topic_key

**Examples**:
```
/content-profile
```
Then describe what you want to change in natural language:
- "Cambiá la voz a más informal"
- "Agregá un modo 'launch' para posts de lanzamiento"
- "El recipe technical-depth debería incluir linkedin-article"
- "Quiero agregar visual_identity con colores azul y gris"
- "Necesito un nuevo recipe para posts de opinión rápida"

**Version detection**: Detects schema version (V1.1, V2, V3, or V4) and offers appropriate upgrade options. V1.1 and V2 configs can be updated while preserving backward compatibility.

---

## `/content-new [cycle]`

**When to use**: To start a complete content generation cycle from scratch.

**Arguments**: Cycle name (optional — defaults to `YYYY-MM-DD`)

**Inline flags**:

| Flag | Description | Example |
|------|-------------|---------|
| `--window <duration>` | Scan window | `--window 3d`, `--window 1w` |
| `--repos <list>` | Repos to scan | `--repos myapp,api` |
| `--name <name>` | Custom cycle name | `--name sprint-42` |
| `--auto` | Automatic mode | `--auto` |
| `--interactive` | Interactive mode | `--interactive` |
| `--recipe <id>` | Use a recipe | `--recipe technical-depth` |
| `--mode <id>` | Override mode | `--mode story` |
| `--platform <id>` | Override platform | `--platform linkedin-short` |
| `--formats <list>` | **V3** — Override formats for this cycle | `--formats linkedin-post,linkedin-carousel` |
| `--series` | **V3** — Add `linkedin-post-series` to resolved formats (additive) | `--series` |
| `--image` | After publish, auto-launch image brief generation | `--image` |

**Examples**:
```
/content-new
/content-new --window 1w --auto
/content-new --recipe technical-depth --interactive
/content-new --recipe quick-take --auto --window 3d
/content-new --name sprint-review --mode story
/content-new --recipe technical-depth --series
/content-new --recipe personal-story --image --auto
/content-new --formats linkedin-post,linkedin-carousel --window 2w
```

**Resolution precedence** (when multiple flags are combined):
```
--formats (explicit override — highest)
  └── --series (additive to already-resolved formats)
        └── recipe.formats
              └── defaults.active_formats
                    └── hardcoded fallback: ["linkedin-post"]

--recipe → --mode → --platform → defaults → V1.1 fallback
```

- `--formats` overrides the recipe's `formats` field entirely for this cycle
- `--series` is additive — it adds `linkedin-post-series` on top of whatever formats are already resolved (deduplicates automatically)
- If `--recipe` is given, its bundled mode, platforms, and formats are used unless overridden
- If none are given, `default` mode, `linkedin` platform, and `linkedin-post` format are used

**Cycle state**: All resolved values are saved in `content/{cycle}/state` so the cycle can be recovered if the session is interrupted.

---

## `/content-continue [cycle]`

**When to use**: To resume a cycle that was paused or interrupted.

**Arguments**: Cycle name (optional — uses today's date if not provided)

**What it does**:
1. Checks cycle state in engram
2. Determines which phases completed from available artifacts
3. Runs the next pending phase
4. Respects execution mode (interactive vs. automatic) from the saved state
5. **V3**: If resuming a draft phase with an incomplete matrix, re-launches only the failed cells (not all cells)

**Example**:
```
/content-continue
/content-continue 2026-04-12
/content-continue sprint-42
```

---

## `/content-ff [cycle]`

**When to use**: To run all remaining phases in one shot (automatic mode).

**Arguments**: Cycle name (optional — uses today's date)

**Flags**:

| Flag | Description |
|------|-------------|
| `--image` | After publish completes successfully, auto-launch image brief generation |

**What it does**:
- Checks which phases are already complete
- Runs all remaining phases back-to-back
- Shows a combined summary at the end
- No pausing between phases
- With `--image`: if publish succeeds (or partially succeeds), auto-launches content-image after publish

**Example**:
```
/content-ff
/content-ff 2026-04-12
/content-ff --image
```

---

## `/content-image [cycle] [--post N] [--slides]`

**When to use**: To generate visual briefs and AI image prompts for published posts in a cycle. Can be run standalone or triggered automatically via `--image` flag.

**Arguments**:
- `cycle` — cycle name (optional — uses most recent cycle if not provided)
- `--post N` — process only the N-th published post (1-indexed alphabetical order)
- `--slides` — generate per-slide briefs for carousels and per-section briefs for articles (by default, only the cover/header image is briefed)

**What it does**:
1. Reads `visual_identity` from init config (V4 only) — if absent, uses neutral professional defaults (NOT an error)
2. Reads final published post files from `{output_dir}/{cycle}/final/`
3. Dispatches by `format_type`: post, carousel, article, series
4. Writes visual briefs with Midjourney/Flux prompts, DALL-E prompts, and alt text
5. Output: `{output_dir}/{cycle}/images/` — filesystem only, NOT saved to engram

**Prerequisite**: `/content-new` (or `/content-continue`) must have completed the publish phase. If no final posts exist, the command warns the user and stops.

**Examples**:
```
/content-image
/content-image 2026-04-12
/content-image --post 1
/content-image --slides
/content-image 2026-04-12 --post 2 --slides
```

---

## Execution Modes

### Interactive Mode (default)
After each phase:
1. Shows a concise summary of what the phase produced
2. Shows what the next phase will do
3. Asks: "Continue? / Continuamos?"
4. Accepts: yes/continue, no/stop, or feedback to adjust before the next phase

### Automatic Mode
- Runs all phases back-to-back without pausing
- Shows a final combined summary only
- Use for fully automated runs (no human-in-the-loop needed)

---

## Startup Questions

When `/content-new` is invoked without inline flags, the orchestrator asks:

1. **Execution mode**: Interactive or Automatic?
2. **Time window**: How far back to scan? (default: 1 week)
3. **Repos**: All configured repos or specific ones?
4. **Cycle name**: Auto `YYYY-MM-DD` or custom?
5. **Recipe/Mode** (V2+): Use a recipe? Or which mode to apply?

If inline flags are provided, the corresponding questions are skipped.

---

## Cycle State

The orchestrator saves cycle state after each startup and phase completion:

```yaml
# Engram topic_key: content/{cycle}/state
current_phase: scan | ideate | draft | publish | complete
execution_mode: interactive | automatic
time_window: "1 week"
repos: ["/path/to/repo1"]
cycle_name: "2026-04-12"
started_at: "2026-04-12T10:00:00Z"

# V2 additions
active_recipe: "technical-depth"   # null if no recipe
active_mode: "educational"         # resolved mode id
active_platforms: ["linkedin"]     # resolved platform ids
config_version: "4.0"              # "1.1", "2.0", "3.0", or "4.0"

# V3 additions (format-aware drafting)
active_formats: ["linkedin-post", "linkedin-carousel"]  # resolved format list
draft_matrix_total: 6              # total idea×format cells (e.g., 3 ideas × 2 formats)
draft_matrix_completed: 6          # cells that finished successfully
draft_matrix_failed: []            # list of "(idea_id,format)" strings for failed cells
```

This state is used for recovery in `/content-continue` and for passing context to sub-agents.
