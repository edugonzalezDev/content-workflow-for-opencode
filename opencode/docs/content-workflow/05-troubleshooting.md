# Content Workflow V4 — Troubleshooting

## Common Issues

---

### "No creator profile found. Run /content-init first."

**Cause**: No config exists in engram for this project.

**Fix**: Run `/content-init` to set up the content workflow.

```
/content-init
```

---

### "Config is V1.1 / V2 / V3. Consider upgrading."

**Cause**: Your config was created before the current version. It still works with backward compatibility, but newer features won't be available.

| Your version | Missing features |
|-------------|-----------------|
| V1.1 | Recipes, modes, multi-format drafting, series, image generation |
| V2 | Multi-format drafting (`formats` field), series, image generation |
| V3 | Visual identity for image briefs |

**Fix (optional)**: Run `/content-profile` and request the upgrade:

```
/content-profile
```
Then say: "Quiero migrar a V4 — agregar visual_identity y formatos en recipes."

---

### Recipe not found: `--recipe my-recipe`

**Cause**: The recipe ID doesn't exist in your `content_recipes` config.

**Fix**: Check what recipes you have, or add a new one:

```
/content-profile
```
Then say: "Mostrá mis recipes actuales" or "Agregá un recipe llamado my-recipe con..."

---

### Mode not found: `--mode my-mode`

**Cause**: The mode ID doesn't exist in your `content_modes` config.

**Fix**:

```
/content-profile
```
Then say: "Mostrá mis content_modes" or "Agregá un modo llamado my-mode con..."

---

### Unsupported format / format not recognized

**Cause**: A format ID in `active_formats` doesn't match any known platform profile (e.g., `linkedin-reel` doesn't exist).

**Behavior**: The system skips that format for all ideas. Other formats are processed normally — this is NOT a blocking error.

**Fix**: Check your config for valid format IDs (`linkedin-post`, `linkedin-carousel`, `linkedin-article`, `linkedin-post-series`) or add a custom platform profile:

```
/content-profile
```
Then say: "Agregá un platform profile para `my-custom-format` con format_type: post."

---

### Series subdirectory not found

**Cause**: Publish wrote a series, but the subdirectory (`post-{n}-{slug}-series/`) wasn't created or its `pX.md` files are missing.

**Behavior**: This is a per-series error — the content-publish agent logs it and continues with other posts. The parent `post-{n}-{slug}-linkedin-post-series.md` may still exist.

**Fix**:
1. Check if the series subdirectory was created: `ls {output-dir}/{cycle}/final/`
2. If missing, re-run the publish phase with `/content-continue` — the draft still exists in `content/{cycle}/drafts/linkedin-post-series`
3. If the publish phase already completed with partial success, the draft artifact is still in engram; you can resume from draft

---

### Draft phase blocked: "Cannot find creator profile"

**Cause**: The orchestrator didn't forward the creator profile to the draft sub-agent, OR the config doesn't have a `creator_core` or `creator_profile` section.

**Fix**:
1. If the config is missing: run `/content-init`
2. If the config exists but forwarding failed: retry with `/content-continue` — `mem_search` may have had a transient issue
3. If the issue persists, run `/content-profile` to verify the config is intact

---

### Draft matrix partially failed

**Cause**: Some `(idea, format)` cells failed during parallel draft generation. The publish phase can still proceed with completed cells.

**What the orchestrator reports**:
```
Drafts complete with partial failures.
- 4 cells succeeded, 2 failed: [idea-2,linkedin-carousel], [idea-3,linkedin-article]
- Proceeding to publish with 4 completed drafts.
```

**Fix (retry failed cells)**:
1. Run `/content-continue` — the orchestrator reads `draft_matrix_failed` from cycle state and re-launches only the failed cells
2. After retry, the orchestrator merges new results into the existing per-format engram keys and rebuilds the index

**Fix (skip and proceed)**:
- In automatic mode: publish proceeds with completed drafts automatically
- In interactive mode: the orchestrator asks — say "Continuá con los que están completos" to proceed to publish

---

### Ideate phase produces off-brand ideas

**Cause**: The creator profile (voice, niche, anti-patterns) isn't being applied correctly.

**Diagnosis**: Check if the cycle has an active mode/recipe. Run:
```
/content-continue
```
If the orchestrator shows "Creator source: v1.1-compat", your config is V1.1 — upgrade with `/content-profile`.

**Fix**: Either upgrade to V2+ (add `creator_core`) or ensure the V1.1 `creator_profile` has `niche`, `anti_patterns`, and `voice` populated.

---

### Draft variants are all too similar

**Cause**: `variant_strategies` are either missing or too similar.

**Fix**:

```
/content-profile
```
Then say: "Las variant_strategies del modo educational son muy similares. Cambiá la variante C a un enfoque más crítico/opinativo."

Or use a different recipe with a more distinct variant set (e.g., `personal-story` instead of `technical-depth`).

---

### Posts are too long / too short

**Cause**: Platform `char_range` doesn't match expectations, or the mode's `preferred_length` is wrong.

**Fix**:
1. Update the platform profile:
   ```
   /content-profile
   ```
   Then say: "El rango de caracteres de LinkedIn debería ser 1000-1500."

2. Or use a different platform profile (e.g., `linkedin-short` for shorter posts).

3. Or switch recipes — `quick-take` uses `linkedin-short` by default.

---

### Carousel character limit warnings

**Cause**: Individual carousel slides have per-slide word counts, not char ranges. The `words_per_slide_max` in the platform profile is a soft advisory; content-publish logs warnings but does NOT block.

**Fix**: These are advisory warnings per slide — review and trim manually if needed. They don't prevent the final file from being created.

---

### Series length advisory warnings

**Cause**: A series post (pX.md) exceeds the `char_range` for `linkedin-post-series`. The publish agent logs a warning but continues.

**Behavior**: The final files are still created. Char warnings are per-post, advisory only.

**Fix**: Review the flagged pX.md files manually and trim if needed.

---

### `/content-image` — No final posts found

**Cause**: No `post-*.md` files exist in `{output_dir}/{cycle}/final/` — either publish hasn't run yet, or it failed.

**Fix**: Run the full pipeline first:
```
/content-new
```
Or resume a paused cycle:
```
/content-continue
```
Then re-run:
```
/content-image
```

This is NOT a fatal error — the command warns and stops gracefully.

---

### `/content-image` — visual_identity absent

**Cause**: Your config is V3 (no `visual_identity` section) or you skipped that step during init.

**Behavior**: NOT an error. The content-image agent uses neutral professional defaults:
- style: flat-illustration
- mood: professional, clear, approachable
- palette: neutral blues, grays, white

**Fix (if you want brand-specific visuals)**:

```
/content-profile
```
Then say: "Quiero agregar visual_identity con estilo flat, colores azul y blanco, y sin texto en imágenes."

---

### Scan produces no commits / empty activity

**Cause**: Either the scan window is too narrow, or the repos had no activity.

**Fix**:
```
/content-new --window 2w
```
Or extend the window in your defaults:
```
/content-profile
```
Then say: "Cambiá el scan_window default a 2 semanas."

---

### `/content-continue` resumes from the wrong phase

**Cause**: Cycle state in engram is incorrect or missing.

**Fix**:
1. Check cycle state — the orchestrator will show which phases it thinks are complete
2. If state is wrong, tell the orchestrator directly: "El scan ya está completo, empezá desde ideate"
3. To force a fresh cycle, use a different cycle name: `/content-new --name fresh-cycle`

---

### Engram search returns no results for cycle artifacts

**Cause**: The phase that should have produced the artifact may have failed silently, OR the project name doesn't match.

**Diagnosis**:
- Check the project name — it must be consistent across all commands in the same project
- Check if the file exists on disk: `{output-dir}/{cycle}/` (sub-agents also write to filesystem)
- If file exists, manually trigger the next phase with `/content-continue`

---

## V1.1 → V4 Migration Checklist

If upgrading an existing config to V4:

- [ ] Run `/content-profile` and choose "migrate to V4"
- [ ] Verify `creator_core` mirrors your existing `creator_profile` fields (if V1.1)
- [ ] Review built-in recipes — verify each has a `formats` list (V3 requirement)
- [ ] Add `format_fitness` section if missing (V3 requirement)
- [ ] Add `defaults.active_formats` as a fallback format list
- [ ] Optional: add `visual_identity` for brand-specific image briefs (V4)
- [ ] Test with: `/content-new --recipe technical-depth --interactive`

The old `creator_profile` and `platforms` sections can stay as fallbacks indefinitely.

---

## Debugging Mode

If the orchestrator is behaving unexpectedly, inspect the cycle state directly:

> "Mostrá el estado del ciclo {cycle-name}"

The orchestrator will call `mem_search("content/{cycle}/state")` and display the full state, including `active_recipe`, `active_mode`, `active_platforms`, `active_formats`, `config_version`, `draft_matrix_total`, `draft_matrix_completed`, and `draft_matrix_failed`.
