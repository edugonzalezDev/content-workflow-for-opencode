# Content Workflow for Opencode

Workspace espejo para evolucionar el sistema de content workflow como si fuera un repo separado.

## Qué contiene

- `commands/` — comandos slash del workflow
- `prompts/content/` — prompts del orquestador y fases
- `skills/` — skills del workflow de contenido
- `docs/content-workflow/` — documentación funcional y operativa
- `opencode.json` — referencia de agentes/config actual de opencode

## Flujo recomendado

1. Hacé cambios acá.
2. Versionalos con git en este workspace.
3. Cuando quieras probarlos en Opencode, copiá los archivos relevantes a:
   - `/home/lab/.config/opencode/commands/`
   - `/home/lab/.config/opencode/prompts/content/`
   - `/home/lab/.config/opencode/skills/`
   - `/home/lab/.config/opencode/docs/content-workflow/`
   - `/home/lab/.config/opencode/opencode.json` (solo si cambió algo de agentes)

## Scripts de sync

Hay dos scripts para evitar copiar todo a mano:

- `scripts/sync-to-opencode.sh` — copia este workspace hacia `/home/lab/.config/opencode`
- `scripts/sync-from-opencode.sh` — trae cambios desde `/home/lab/.config/opencode` a este workspace

Uso:

```bash
bash scripts/sync-to-opencode.sh
bash scripts/sync-from-opencode.sh
```

## Makefile

Atajos disponibles:

```bash
make sync-to
make sync-from
make status
```

## Nota

Este workspace NO está sincronizado automáticamente con `/home/lab/.config/opencode`.
Es un espacio de evolución y versionado. La copia de vuelta a opencode se hace manualmente.
