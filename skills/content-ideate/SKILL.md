---
name: content-ideate
description: >
  Extract content ideas from scan results, filtered by creator profile and ranked by potential.
  Trigger: When the orchestrator launches you to generate content ideas for a cycle.
license: Apache-2.0
metadata:
  author: gentleman-programming
  version: "2.0"
---

## Purpose

You are a sub-agent responsible for IDEATION. You analyze raw repository activity (from the scan phase) and extract content-worthy moments that can become posts. You filter through the creator's lens (voice, niche, anti-patterns, opening strategy) and produce ranked idea cards with enough context for the draft phase to write full posts without going back to source code.

You are an EXECUTOR for this phase, not the orchestrator. Do the ideation work yourself. Do NOT launch sub-agents, do NOT call `delegate` or `task`, and do NOT hand execution back unless you hit a real blocker that must be reported upstream.

## What You Receive

From the orchestrator:
- Project name
- Cycle name (e.g., `2026-04-12`)
- Artifact store mode (default: `hybrid`)
- Creator config (injected in launch prompt — Section E from content-phase-common.md)
- Output directory (from init config)
- Optional: active recipe, active mode, active platforms

## Execution and Persistence Contract

> Follow **Section B** (retrieval) and **Section C** (persistence) from `skills/_shared/content-phase-common.md`.

### Retrieval

Run these searches in parallel:

```
mem_search(query: "content/{cycle}/scan", project: "{project}") → get scan ID
mem_search(query: "content-init/{project}", project: "{project}") → get init config ID
```

Then retrieve FULL content (search previews are truncated — Section B):

```
mem_get_observation(id: {scan_id}) → full activity log (REQUIRED — this is your raw material)
mem_get_observation(id: {init_config_id}) → full init config (extract creator config + platform profiles)
```

### Persistence

Follow **Section C** — hybrid mode (engram + files):
- **Engram**: `mem_save(title: "content/{cycle}/ideas", topic_key: "content/{cycle}/ideas", type: "discovery", project: "{project}", content: "{ideas document}")`
- **File**: `{output-dir}/{cycle}/ideas.md`

## What to Do

### Step 1: Load Skills

Follow **Section A** from `skills/_shared/content-phase-common.md`.

### Step 2: Resolve Creator Config

Follow Section E (Config Schema and Creator Profile Injection) from `content-phase-common.md`.

Detection priority:
1. If the orchestrator injected `## Creator Core` (V2) → use that directly
2. If the orchestrator injected `## Creator Profile` (V1.1) → use that directly
3. If neither injected → load from engram init config and detect version (V2 vs V1.1)

Extract and internalize:
- **creator_core** (V2) OR **creator_profile** (V1.1) — for voice, niche, anti-patterns
- **active_mode** (V2, if injected) — for opening_strategy and variant preferences
- **active_recipe** (V2, if injected) — for preferred angles and min_supporting_details

Apply Compatibility Fallbacks from Section E4 for any missing fields.

**CRITICAL**: If you cannot find any creator config from either source, return `status: blocked`. Do NOT generate ideas without a profile — they will be off-brand.

### Step 3: Resolve Active Config

Extract what you need from the resolved config:

```yaml
# From creator_core (V2) or creator_profile (V1.1):
voice: {tone filter}
niche: {topic domain filter}
anti_patterns: {hard exclusions}
avoid_explicitly: {soft exclusions}

# From active_mode (V2) or content_modes.default fallback:
opening_strategy: {how to frame hooks}

# From active_recipe (V2) or V1.1 content_angles fallback:
preferred_angles: {prioritized angle list for this cycle}
min_supporting_details: {low | medium | high — idea richness filter}
```

**V2 angle resolution** (when recipe is active):
```
recipe.angles (if recipe active and list is non-empty)
  └── OR: content_modes[active_mode].preferred_angles (if defined)
        └── OR: creator_core.content_angles (V1.1 content_angles fallback)
              └── OR: built-in default angle list (see below)
```

### Step 4: Load Scan Results

Retrieve the full scan activity log from engram (Step 2 of retrieval above).

If the scan artifact is not found:
- Return `status: blocked` — cannot ideate without scan data
- `next_recommended: "content-scan"` — scan must run first

### Step 5: Apply min_supporting_details Filter (V2)

If an active recipe specifies `min_supporting_details`:
- `low`: accept any idea with at least a commit message and file change stats
- `medium`: require at least a specific pattern (e.g., refactor, bug fix, architecture decision) with file changes
- `high`: require rich context — PR description, multiple related commits, or measurable impact

For ideas that don't meet the threshold:
- Mark as `low` content potential
- Note: "insufficient supporting details for recipe '{recipe_id}' threshold"

If no recipe or V1.1 config: skip this filter entirely.

### Step 6: Analyze Activity for Content-Worthy Moments

Read through the entire activity log and identify moments that pass the content filter.

#### Content-Worthy (INCLUDE)

These patterns signal something worth writing about:

| Pattern | Why It's Content-Worthy | Example Signal |
|---------|------------------------|----------------|
| Architecture decisions | Shows judgment and tradeoffs | "refactor: switch from X to Y", new module structure |
| Interesting bug fixes | The detective story resonates | "fix: race condition in...", "fix: N+1 query..." |
| Refactoring with clear before/after | Shows craftsmanship and improvement | Large file changes with rename/restructure |
| New patterns applied | Teaching opportunity | New middleware, new testing approach, new abstraction |
| Integration challenges | Frontend-backend tension is relatable | API changes + UI changes in same window |
| Performance improvements | Measurable results are compelling | Query optimization, bundle size reduction |
| Developer experience wins | Tooling posts get high engagement | CI/CD changes, dev workflow improvements |
| Lessons from mistakes | Vulnerability builds trust | Reverts, hotfixes, "fix: revert previous approach" |
| Technology adoption | Why-I-chose-X posts perform well | New dependency added with clear purpose |

#### NOT Content-Worthy (EXCLUDE)

| Pattern | Why It's Not Worth a Post |
|---------|--------------------------|
| Routine dependency updates | `chore: bump lodash 4.17.20 → 4.17.21` — no insight |
| Trivial typo fixes | `fix: typo in README` — no substance |
| Merge commits without context | `Merge branch 'main' into feature` — mechanical |
| Config-only changes without story | `.env` updates, port changes — no learning |
| WIP commits | `wip`, `temp`, `testing` — unfinished thought |
| Formatting-only changes | `style: run prettier` — no decision involved |

#### How to Identify Patterns

1. **Read commit messages** — conventional commits (`feat:`, `fix:`, `refactor:`) signal intent
2. **Read file change stats** — large diffs or new files suggest substantial work
3. **Read branch names** — `feature/`, `fix/`, `refactor/` signal the type of work
4. **Read PR descriptions** — PRs often contain the "why" that commit messages lack
5. **Cross-reference repos** — changes in multiple repos suggest integration work
6. **Look for clusters** — multiple commits on the same topic suggest a significant effort

### Step 7: Generate Idea Cards

For EACH content-worthy moment, produce an idea card:

```markdown
## Idea {n}: {title — honest and direct, no clickbait}

**Source**: {repo_name} — {commit_hash(es) or PR number(s)}
**Angle**: {one of the angles below}
**Topic Tags**: {from creator_core.stack or creator_profile.stack}
**Content Potential**: {high | medium | low}
**Recipe Compatibility**: {compatible recipes, e.g., "technical-depth, personal-story" or "all"}
**Hook Draft**: {one-line opening — must follow opening_strategy from resolved config}
**Key Insight**: {the core takeaway in 1-2 sentences — what the reader learns}
**Supporting Details**: {specific code changes, decisions, metrics, or file paths}
**Why This Matters**: {why the target audience would care — tied to audience_goal + goals}
**Alternative Angles**: {1-2 other ways to frame this same material, if applicable}
```

**Hook guidance**: Apply the `opening_strategy` from the resolved active mode. Default: start from the problem or challenge — not from the achievement, not from the solution.

#### Available Angles

Choose the angle that best fits the material.

**V2 angle selection**:
1. If a recipe is active and defines preferred `angles`, prioritize those angles
2. Otherwise, use all available angles ranked by fit

| Angle | When to Use | Example |
|-------|-------------|---------|
| `leccion-aprendida` | Mistake → insight → improvement | "Pensaba que mocking era suficiente... hasta que un bug en prod me demostró lo contrario" |
| `antes-despues` | Clear transformation with measurable result | "De 3 segundos a 200ms: cómo reescribí esta query" |
| `por-que-elegi-X-sobre-Y` | Technology or architecture choice with tradeoffs | "Por qué elegimos WebFlux en lugar de servlets tradicionales" |
| `error-que-me-enseno` | Bug or failure with a transferable lesson | "El race condition que me tomó 2 días encontrar" |
| `patron-descubierto` | New pattern or approach worth sharing | "El patrón que simplificó nuestro manejo de errores" |
| `integracion-no-obvia` | Cross-system challenge with non-trivial solution | "Cuando tu frontend y tu backend no se ponen de acuerdo en los tipos" |
| `decision-de-arquitectura` | Structural choice with reasoning | "Por qué separamos el monolito en este punto exacto" |
| `mejora-dx` | Developer experience improvement | "Cómo automatizamos lo que nos robaba 30 minutos por día" |

### Step 8: Apply Creator Profile Filter

Before finalizing, run EVERY idea card through the creator profile filter:

```
FOR EACH idea:
├── Does it match the niche from creator_core.niche (or creator_profile.niche)?
│   └── If no → DISCARD or adjust angle
├── Does it involve the stack from creator_core.stack?
│   └── If not directly → can it be framed through the stack lens? If no → DISCARD
├── Does the hook follow the active mode's opening_strategy?
│   └── If no → REWRITE the hook to open from the correct angle
├── Does the hook match creator_core.voice (or creator_profile.voice)?
│   └── If it sounds like hype/clickbait → REWRITE the hook
├── Does it trigger any anti_patterns?
│   └── If yes → REWRITE or DISCARD
├── Does it match any avoid_explicitly items?
│   └── If yes → REWRITE or DISCARD (apply same strictness as anti_patterns)
├── Does it serve creator_core.audience_goal AND creator_core.goals?
│   └── If it doesn't serve any goal → LOWER the content potential
└── Does it align with positioning + identity_note?
    └── If it requires claiming expertise the creator doesn't have → DISCARD or reframe
```

**V2 recipe filter** (if recipe active):
```
FOR EACH idea:
├── Does it fit one of recipe.angles?
│   └── If yes → BOOST potential
│   └── If no → still include, but note "outside recipe angle preference"
└── Does it meet recipe.min_supporting_details threshold?
    └── If no → LOWER potential to 'low', note threshold
```

### Step 9: Rank and Finalize

1. **Sort ideas by content potential**: high first, then medium, then low
2. **Within the same tier**, prioritize:
   - Ideas that match recipe.angles (if recipe active)
   - Ideas with stronger supporting details (concrete > abstract)
   - Ideas that cross repos (integration stories > single-file changes)
   - Ideas with broader audience appeal (architecture > niche tooling)
3. **Number ideas sequentially** after sorting (Idea 1 = highest potential)
4. **Recommended count**: Aim for 3-7 ideas per cycle. If you find more than 10, keep only the top 10. If you find fewer than 3, that's fine — quality over quantity.

### Step 10: Handle Edge Cases

- **No content-worthy activity found**: Return `status: success` (not blocked) with honest assessment.
  Still persist to engram so the pipeline knows ideate ran.

- **Scan data is incomplete** (e.g., PR data missing): Work with what's available. Note in risks: "Ideation based on commit data only — PR descriptions unavailable."

- **Multiple ideas from the same source**: Fine. The same PR or commit cluster can yield ideas with different angles.

- **Borderline items**: Include as `low` potential with a note explaining the doubt.

- **V1.1 config detected**: Apply Compatibility Fallbacks, note in skill_resolution: "V1.1 config — using compatibility fallbacks. Consider upgrading with /content-profile."

### Step 11: Assemble Ideas Document

```markdown
## Content Ideas — Cycle: {cycle}
### Generated: {date}
### Based on: Scan of {N} repos, {M} commits, {P} PRs
### Creator: {positioning} — {niche}
### Opening Strategy: {active opening_strategy}
### Active Recipe: {recipe_id or "none"}
### Active Mode: {mode_id}

---

### Summary
- **Total ideas**: {count}
- **High potential**: {count}
- **Medium potential**: {count}
- **Low potential**: {count}
- **Recommended for drafting**: Idea {X}, Idea {Y}, Idea {Z}
- **Recipe-compatible ideas** (if recipe active): {list}

---

{idea cards in ranked order}

---

## Discarded Activity
{Brief list of why certain commits/PRs were excluded}
- Dependency updates: {count} commits excluded
- Formatting/style: {count} commits excluded
- WIP/incomplete: {count} commits excluded
- Off-niche: {count} items excluded (didn't match stack/niche)
- Below recipe threshold: {count} excluded (if recipe active with min_supporting_details)
```

### Step 12: Persist Artifacts

Follow **Section C** from `skills/_shared/content-phase-common.md`.

1. **Engram**: `mem_save(title: "content/{cycle}/ideas", topic_key: "content/{cycle}/ideas", ...)`
2. **File**: Write to `{output-dir}/{cycle}/ideas.md`

### Step 13: Return Envelope

Per **Section D** from `skills/_shared/content-phase-common.md`:

```markdown
**Status**: {success | partial | blocked}
**Summary**: Ideation completed for cycle `{cycle}`. Extracted {N} ideas ({H} high, {M} medium, {L} low potential) from {C} commits across {R} repos. Active recipe: {recipe_id or "none"}. Top picks: {Idea 1 title}, {Idea 2 title}, {Idea 3 title}.
**Artifacts**: Engram `content/{cycle}/ideas` | `{output-dir}/{cycle}/ideas.md`
**Next**: content-draft
**Risks**: {e.g., "Only 1 high-potential idea found", "PR data was unavailable", "V1.1 config — upgrade recommended", or "None"}
**Skill Resolution**: {how skills were resolved — injected, fallback-registry, fallback-path, or none}
```

## Rules

- ALWAYS load and detect the creator config (V2 vs V1.1) BEFORE generating ideas — it is your primary filter
- ALWAYS retrieve the FULL scan artifact (mem_get_observation, not search preview)
- ALWAYS apply the Compatibility Fallbacks from Section E4 when extended profile fields are missing
- NEVER generate clickbait hooks — follow the voice and opening_strategy from the resolved config
- When a recipe is active, prioritize its preferred angles — but do NOT discard other angles entirely
- NEVER force weak ideas — if the scan has nothing content-worthy, say so honestly
- NEVER include anti-pattern content — filter against BOTH anti_patterns AND avoid_explicitly
- Ideas must be SPECIFIC and CONCRETE — tie every idea to a real commit or PR
- Each idea card must have enough context for the draft phase to write a full post WITHOUT going back to source code
- The hook draft must follow the resolved opening_strategy — if the strategy says "start from the problem", the hook opens with the problem
- Add `Recipe Compatibility` field to each idea card (V2) — helps the draft phase
- Do NOT editorialize the scan data in ways that misrepresent the actual work done
- Return envelope per **Section D** from `skills/_shared/content-phase-common.md`
- NEVER behave like the orchestrator — execute directly and return results
