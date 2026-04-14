# Content Workflow V2 — Overview

The content workflow transforms git repository activity into platform-ready posts through a multi-phase AI pipeline. V2 introduces four first-class configuration concepts — `creator_core`, `content_modes`, `platform_profiles`, and `content_recipes` — while remaining fully backward compatible with V1.1 configs.

## Pipeline Topology

```
/content-init  (once per project — bootstrap config)
/content-profile  (anytime — edit V2 config sections)
       |
       ↓
/content-new [cycle] ─────────────────────────────────────
       |
  ┌────▼──────────────────────────────────────────────┐
  │  ORCHESTRATOR (content-orchestrator agent)         │
  │                                                    │
  │  1. Init guard (check/run content-init)            │
  │  2. Startup questions (mode, window, repos, name)  │
  │  3. Recipe/Mode/Platform resolution                │
  │  4. Create cycle state in engram                   │
  │                                                    │
  │  → content-scan                                    │
  │  → content-ideate (with resolved config)           │
  │  → content-draft  (with resolved config)           │
  │  → content-publish (with resolved config)          │
  └────────────────────────────────────────────────────┘
```

### Commands

| Command | Agent | Description |
|---------|-------|-------------|
| `/content-init` | sub-agent | One-time setup: repos, creator core, modes, platforms, recipes |
| `/content-profile` | sub-agent | Edit V2 config sections without re-running init |
| `/content-new [cycle]` | orchestrator | Start a new cycle (scan → ideate → draft → publish) |
| `/content-continue [cycle]` | orchestrator | Resume the next pending phase in a cycle |
| `/content-ff [cycle]` | orchestrator | Fast-forward all remaining phases without pausing |

### Inline Args for `/content-new`

```
/content-new --window 3d --repos myapp,api --name my-cycle --auto
/content-new --recipe technical-depth --mode educational --platform linkedin
/content-new --recipe quick-take
```

| Arg | Description |
|-----|-------------|
| `--window <duration>` | Scan window (e.g., `3d`, `1w`, `2w`) |
| `--repos <list>` | Comma-separated repo paths or names |
| `--name <name>` | Custom cycle name (overrides date default) |
| `--auto` | Automatic mode (no pauses between phases) |
| `--interactive` | Interactive mode (approve each phase) |
| `--recipe <id>` | Activate a specific content recipe |
| `--mode <id>` | Override the active content mode |
| `--platform <id>` | Target a specific platform profile |

## V2 Config Architecture

V2 adds four top-level sections alongside the V1.1 sections:

```
config
├── repositories          (V1.1 — unchanged)
├── output_directory      (V1.1 — unchanged)
├── defaults              (V1.1 — unchanged)
├── creator_core          (V2 — replaces flat creator_profile)
├── content_modes         (V2 new)
├── platform_profiles     (V2 new — replaces flat platforms section)
└── content_recipes       (V2 new)
```

V1.1 configs continue to work. See `01-schema.md` for the full compatibility mapping.

## Phase Dependency Graph

```
content-init (prerequisite)
       |
content-scan     → produces: content/{cycle}/scan
       |
content-ideate   → consumes: scan + config
                 → produces: content/{cycle}/ideas
       |
content-draft    → consumes: ideas + config
                 → produces: content/{cycle}/drafts + files
       |
content-publish  → consumes: drafts + config
                 → produces: content/{cycle}/published + final files
```

Each phase persists to **both** engram (cross-session) and the filesystem (human-readable). See `04-agent-flow.md` for the full orchestration protocol.

## V2 Key Concepts

### `creator_core`
The creator's permanent identity: voice, language, anti-patterns, niche, stack. Shared base across all modes. This is the single source of truth for WHO is writing.

### `content_modes`
Named presets that override or extend the core for different content *types* (e.g., `educational`, `story`, `quick-take`). A mode adjusts tone, opening strategy, variant strategy, and ideal length without changing core identity.

### `platform_profiles`
Per-platform formatting rules (character limits, hashtags, emojis, CTA style). Replaces the flat `platforms` section in V1.1 with a richer structure that supports multiple platforms.

### `content_recipes`
Pre-configured production bundles. A recipe specifies which mode to use, which platforms to target, how many variants to produce, preferred angles, and any extra constraints. Recipes are the primary UX affordance for `/content-new`.

## Schema Version

| Version | Features |
|---------|----------|
| `1.0` | `creator_profile` (core fields only), `platforms` (flat) |
| `1.1` | + extended profile fields (`language`, `opening_strategy`, `goals`, `content_angles`, `variant_strategies`, `avoid_explicitly`, `identity_note`) |
| `2.0` | + `creator_core`, `content_modes`, `platform_profiles`, `content_recipes`; V1.1 fields become compatibility aliases |

See also: `01-schema.md`, `02-recipes.md`, `03-commands.md`, `04-agent-flow.md`, `05-troubleshooting.md`.
