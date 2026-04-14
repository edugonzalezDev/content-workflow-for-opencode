# Content Workflow V4 — Overview

The content workflow transforms git repository activity into platform-ready posts through a multi-phase AI pipeline. V4 is the current version — it adds optional visual identity configuration for AI image prompt generation, building on V3 (multi-format parallel drafting) and V2 (creator core, modes, recipes).

## Pipeline Topology

```
/content-init  (once per project — bootstrap config)
/content-profile  (anytime — edit config sections)
       |
       ↓
/content-new [cycle] ─────────────────────────────────────────
       |
  ┌────▼──────────────────────────────────────────────────┐
  │  ORCHESTRATOR (content-orchestrator agent)             │
  │                                                        │
  │  1. Init guard (check/run content-init)                │
  │  2. Startup questions (mode, window, repos, name)      │
  │  3. Recipe/Mode/Platform/Formats resolution            │
  │  4. Create cycle state in engram                       │
  │                                                        │
  │  → content-scan                                        │
  │  → content-ideate (produces format_potential per idea) │
  │  → content-draft × N  (parallel: one agent per        │
  │      idea×format cell — all formats simultaneously)    │
  │  → content-publish (final files per format)            │
  │  → content-image (optional — image briefs V4)          │
  └────────────────────────────────────────────────────────┘
```

### Commands

| Command | Agent | Description |
|---------|-------|-------------|
| `/content-init` | sub-agent | One-time setup: repos, creator core, modes, platforms, recipes, format_fitness, visual identity (optional) |
| `/content-profile` | sub-agent | Edit config sections without re-running init |
| `/content-new [cycle]` | orchestrator | Start a new cycle (scan → ideate → draft → publish) |
| `/content-continue [cycle]` | orchestrator | Resume the next pending phase in a cycle |
| `/content-ff [cycle]` | orchestrator | Fast-forward all remaining phases without pausing |
| `/content-image [cycle]` | orchestrator → sub-agent | Generate visual briefs and AI image prompts for published posts |

### Inline Args for `/content-new`

```
/content-new --window 3d --repos myapp,api --name my-cycle --auto
/content-new --recipe technical-depth --mode educational --platform linkedin
/content-new --recipe quick-take --formats linkedin-post
/content-new --recipe technical-depth --series
/content-new --image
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
| `--formats <list>` | **V3** — Override active formats (e.g., `linkedin-post,linkedin-carousel`) |
| `--series` | **V3** — Adds `linkedin-post-series` to active formats (additive) |
| `--image` | After publish, auto-launch image brief generation for all published posts |

### Args for `/content-image`

```
/content-image 2026-04-14
/content-image 2026-04-14 --post 2
/content-image 2026-04-14 --slides
```

| Arg | Description |
|-----|-------------|
| `[cycle]` | Cycle name (defaults to today's date) |
| `--post N` | Process only post N (1-indexed from final/ directory) |
| `--slides` | Generate per-slide/section briefs for carousels and articles (default: cover only) |

## V4 Config Architecture

V4 adds the optional `visual_identity` section alongside all prior sections:

```
config
├── repositories          (V1.1 — unchanged)
├── output_directory      (V1.1 — unchanged)
├── defaults              (V1.1 + V3: active_formats)
├── creator_core          (V2 — replaces flat creator_profile)
├── content_modes         (V2 new)
├── platform_profiles     (V3 — replaces flat platforms; adds format_type, carousel, article, series)
├── content_recipes       (V3 — adds formats field per recipe, new deep-dive recipe)
├── format_fitness        (V3 new — thresholds for carousel/article/series eligibility)
└── visual_identity       (V4 new — optional; enables content-image phase)
```

V1.1 and V2 configs continue to work. See `01-schema.md` for the full compatibility mapping.

## Phase Dependency Graph

```
content-init (prerequisite)
       |
content-scan     → produces: content/{cycle}/scan
       |
content-ideate   → consumes: scan + config
                 → produces: content/{cycle}/ideas
                             (each idea has format_potential: which formats it suits)
       |
       ↓ [matrix expansion: idea × format]
content-draft    → consumes: single idea card + single format + config
(parallel per    → produces: content/{cycle}/drafts/{format} (per-format key)
 idea×format)              + files: {cycle}/idea-{n}-{slug}-{format}.md
       |
       ↓ [orchestrator merges index]
content-publish  → consumes: drafts index + config
                 → produces: content/{cycle}/published
                           + files: {cycle}/final/post-{n}-{slug}-{format}.md
       |          (series → {cycle}/final/post-{n}-{slug}-series/p1.md...pN.md)
       |
content-image    → consumes: final post files (filesystem)
(optional)       → produces: {cycle}/images/{post-slug}/image-brief.md
                             (filesystem-only — not saved to engram)
```

Each phase (except content-image) persists to **both** engram (cross-session) and the filesystem (human-readable). See `04-agent-flow.md` for the full orchestration protocol.

## Key Concepts by Version

### V2 Concepts

**`creator_core`** — The creator's permanent identity: voice, language, anti-patterns, niche, stack. Shared base across all modes. Single source of truth for WHO is writing.

**`content_modes`** — Named presets that override or extend the core for different content *types* (e.g., `educational`, `story`, `quick-take`). A mode adjusts tone, opening strategy, variant strategy, and ideal length without changing core identity.

**`platform_profiles`** — Per-platform formatting rules. Replaces the flat `platforms` section in V1.1.

**`content_recipes`** — Pre-configured production bundles. A recipe specifies mode, platforms, format list, angles, variant count, and extra constraints.

### V3 Concepts

**`format_type`** — Each platform profile has a `format_type`: `post`, `carousel`, `article`, or `series`. Drives format-specific content generation in draft and publish phases.

**`formats` in recipes** — Each recipe now has a `formats` list (e.g., `["linkedin-post", "linkedin-carousel"]`) that controls which output formats are produced for ideas matching that recipe.

**`format_fitness`** — Config section with per-format thresholds. Determines which formats an idea is eligible for based on its richness (discrete points for carousel, supporting details for article, sequential phases for series).

**`format_potential`** — Field added to each idea card by the ideate phase. Lists which formats the idea is eligible for (e.g., `[linkedin-post, linkedin-carousel]`). Drives the draft matrix expansion.

**Parallel draft matrix** — The orchestrator expands ideas × formats into a matrix and launches all cells simultaneously. One `content-draft` agent per (idea, format) cell.

**`active_formats`** — The set of formats active for the current cycle. Resolved from `--formats` flag → recipe.formats → `defaults.active_formats`.

**`linkedin-post-series`** — A format type (`format_type: series`) for multi-post series (2–7 posts). Requires explicit activation via `--series` flag or recipe.

### V4 Concept

**`visual_identity`** — Optional section collected during `/content-init`. Contains brand style, mood, color palette, typography preferences, and elements to avoid. When present (schema_version: 4.0), the `content-image` phase uses it to generate brand-consistent image prompts. When absent, the image phase uses neutral/professional defaults.

## Schema Version Table

| Version | Features |
|---------|----------|
| `1.0` | `creator_profile` (core fields only), `platforms` (flat) |
| `1.1` | + extended profile fields (`language`, `opening_strategy`, `goals`, `content_angles`, `variant_strategies`, `avoid_explicitly`, `identity_note`) |
| `2.0` | + `creator_core`, `content_modes`, `platform_profiles`, `content_recipes`; V1.1 fields become compatibility aliases |
| `3.0` | + `format_type` in platform_profiles; `formats` field in recipes; `format_fitness` section; `defaults.active_formats`; parallel draft matrix; `linkedin-carousel`, `linkedin-article`, `linkedin-post-series` profiles |
| `4.0` | + `visual_identity` (optional); enables `/content-image` phase with brand-consistent prompts |

See also: `01-schema.md`, `02-recipes.md`, `03-commands.md`, `04-agent-flow.md`, `05-troubleshooting.md`.
