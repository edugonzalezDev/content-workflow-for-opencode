# Content Workflow V2 — Troubleshooting

## Common Issues

---

### "No creator profile found. Run /content-init first."

**Cause**: No config exists in engram for this project.

**Fix**: Run `/content-init` to set up the content workflow.

```
/content-init
```

---

### "Config is V1.1. Consider upgrading to V2 with /content-profile."

**Cause**: Your config was created before V2. It still works, but V2 features (recipes, modes) won't be available.

**Fix (optional)**: Run `/content-profile` and add V2 sections. Your existing V1.1 `creator_profile` and `platforms` sections will remain as fallbacks.

```
/content-profile
```
Then say: "Quiero agregar soporte V2 — agregar creator_core, content_modes, platform_profiles, y content_recipes."

---

### Recipe not found: `--recipe my-recipe`

**Cause**: The recipe ID doesn't exist in your `content_recipes` config.

**Fix**: Check what recipes you have configured, or add the new recipe:

```
/content-profile
```
Then say: "Mostrá mis recipes actuales" or "Agregá un recipe llamado my-recipe con..."

---

### Mode not found: `--mode my-mode`

**Cause**: The mode ID doesn't exist in your `content_modes` config.

**Fix**: Check existing modes, or add the new one:

```
/content-profile
```
Then say: "Mostrá mis content_modes" or "Agregá un modo llamado my-mode con..."

---

### Draft phase blocked: "Cannot find creator profile"

**Cause**: The orchestrator didn't forward the creator profile to the draft sub-agent, OR the config doesn't have a `creator_core` or `creator_profile` section.

**Fix**:
1. If the config is missing: run `/content-init`
2. If the config exists but forwarding failed: retry the cycle — `mem_search` may have had a transient issue
3. If the issue persists: run `/content-continue` to re-launch the draft phase with fresh context

---

### Ideate phase produces off-brand ideas

**Cause**: The creator profile (voice, niche, anti-patterns) isn't being applied.

**Diagnosis**: Check if the cycle has an active mode/recipe. Run:
```
/content-continue
```
If the orchestrator shows "Creator source: v1.1-compat", your config is V1.1 — upgrade with `/content-profile`.

**Fix**: Either upgrade to V2 (add `creator_core`) or ensure the V1.1 `creator_profile` has the `niche`, `anti_patterns`, and `voice` fields populated.

---

### Draft variants are all too similar

**Cause**: `variant_strategies` are either missing or too similar.

**Fix**: Update your content mode's `variant_strategies`:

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
1. Check cycle state: the orchestrator will show which phases it thinks are complete
2. If state is wrong, the orchestrator can be told: "El scan ya está completo, empezá desde ideate"
3. To force a fresh cycle, use a different cycle name: `/content-new --name fresh-cycle`

---

### Engram search returns no results for cycle artifacts

**Cause**: The phase that should have produced the artifact may have failed silently, OR the project name doesn't match.

**Diagnosis**:
- Check the project name — it must be the same across all commands in the same project
- Check if the file exists on disk (sub-agents also write to `{output-dir}/{cycle}/`)
- If file exists, manually trigger the next phase with `/content-continue`

---

## V1.1 → V2 Migration Checklist

If upgrading an existing V1.1 config to V2:

- [ ] Run `/content-profile` and choose "add V2 sections"
- [ ] Verify `creator_core` mirrors your existing `creator_profile` fields
- [ ] Review built-in recipes — customize or add as needed
- [ ] Add at least one named mode beyond `default` if you publish different content types
- [ ] Check that `platform_profiles.linkedin` reflects your actual preferred constraints
- [ ] Optional: add `linkedin-short` profile for quick-takes
- [ ] Test with: `/content-new --recipe technical-depth --interactive`

The V1.1 `creator_profile` and `platforms` sections can stay as fallbacks indefinitely.

---

## Debugging Mode

If the orchestrator is behaving unexpectedly, you can inspect the cycle state directly:

> "Mostrá el estado del ciclo {cycle-name}"

The orchestrator will call `mem_search("content/{cycle}/state")` and display the full state, including `active_recipe`, `active_mode`, and `active_platforms`.
