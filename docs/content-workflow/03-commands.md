# Content Workflow V2 — Commands Reference

## Command List

| Command | Agent | Description |
|---------|-------|-------------|
| `/content-init` | sub-agent | One-time setup: repos, creator core, modes, platforms, recipes |
| `/content-profile` | sub-agent | Edit any V2 config section (creator_core, modes, platforms, recipes) |
| `/content-new [cycle]` | orchestrator | Start a new cycle (scan → ideate → draft → publish) |
| `/content-continue [cycle]` | orchestrator | Resume next pending phase |
| `/content-ff [cycle]` | orchestrator | Run all remaining phases without pausing |

---

## `/content-init`

**When to use**: First time using the content workflow on a project, or to re-configure from scratch.

**What it does**:
1. Collects repository paths to scan
2. Collects `creator_core` (voice, niche, stack, anti-patterns, goals, etc.)
3. Collects `content_modes` (default + optional named modes)
4. Collects `platform_profiles` (LinkedIn and others)
5. Collects `content_recipes` (default starter recipes provided)
6. Validates paths and saves to engram

**Persistence**: Engram only (topic_key: `content-init/{project}`)

**Example**:
```
/content-init
```

**Re-running init**: If a config already exists, init will show it and ask whether to update or keep it. Use `/content-profile` for targeted edits.

---

## `/content-profile`

**When to use**: To edit any part of the V2 config without re-running the full init.

**What it does**:
- Reads the existing full config
- Presents sections for editing based on what you want to change
- Supports editing: `creator_core`, `content_modes`, `platform_profiles`, `content_recipes`
- Preserves: repos, output directory, defaults
- Saves back as an upsert to the same topic_key

**Examples**:
```
/content-profile
```
Then describe what you want to change in natural language:
- "Cambiá la voz a más informal"
- "Agregá un modo 'launch' para posts de lanzamiento"
- "El recipe technical-depth debería tener más variantes"
- "Quiero agregar la plataforma twitter con 280 chars"
- "Necesito un nuevo recipe para posts de opinión rápida"

**V1.1 detection**: If your config is V1.1, `/content-profile` will detect it and offer to:
1. Add V2 sections alongside existing ones (recommended)
2. Continue editing in V1.1 format (no V2 features)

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

**Examples**:
```
/content-new
/content-new --window 1w --auto
/content-new --recipe technical-depth --interactive
/content-new --recipe quick-take --auto --window 3d
/content-new --name sprint-review --mode story
```

**Resolution precedence** (when multiple flags are combined):
```
--recipe → --mode → --platform → defaults → V1.1 fallback
```

- If `--recipe` is given, its bundled mode and platforms are used unless overridden
- If `--mode` is also given, it overrides the recipe's mode
- If `--platform` is also given, it overrides the recipe's platform list
- If none are given, `default` mode and `linkedin` platform are used

**Cycle state**: The resolved recipe/mode/platform is saved in the cycle state artifact (`content/{cycle}/state`) so it can be recovered if the session is interrupted.

---

## `/content-continue [cycle]`

**When to use**: To resume a cycle that was paused or interrupted.

**Arguments**: Cycle name (optional — uses today's date if not provided)

**What it does**:
1. Checks cycle state in engram
2. Determines which phases completed from available artifacts
3. Runs the next pending phase
4. Respects the execution mode (interactive vs. automatic) from the saved state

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

**What it does**:
- Checks which phases are already complete
- Runs all remaining phases back-to-back
- Shows a combined summary at the end
- No pausing between phases

**Example**:
```
/content-ff
/content-ff 2026-04-12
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
5. **Recipe/Mode** (V2 only): Use a recipe? Or which mode to apply?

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
```

This state is used for recovery in `/content-continue` and for passing context to sub-agents.
