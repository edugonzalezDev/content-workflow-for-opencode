# Content Workflow for Opencode

Workspace espejo para evolucionar el sistema de content workflow como si fuera un repo separado.

## Estado actual: Schema V4

El sistema está en **schema_version: 4.0** con soporte completo para:

- **V2**: `creator_core`, `content_modes`, `platform_profiles`, `content_recipes`
- **V3**: formatos múltiples por ciclo (`linkedin-post`, `linkedin-carousel`, `linkedin-article`, `linkedin-post-series`), `format_fitness`, `format_potential` en ideas, drafting paralelo por idea×formato
- **V4**: `visual_identity` (opcional) para generación de prompts de imagen consistentes

## Qué contiene

```
opencode/
  commands/           — comandos slash del workflow
  prompts/content/    — prompts del orquestador y agentes
  skills/             — skills de cada fase del workflow
    content-init/
    content-scan/
    content-ideate/
    content-draft/
    content-publish/
    content-image/    — generación de briefs de imagen (V4)
    content-profile/
    _shared/          — protocolo compartido entre fases
  docs/content-workflow/   — documentación funcional y operativa
  opencode.json       — configuración de agentes
```

## Pipeline

```
/content-init  (una vez por proyecto)
/content-profile  (en cualquier momento — edita secciones del config)
       |
       ↓
/content-new [cycle]
       |
  ┌────▼────────────────────────────────────────────────┐
  │  ORCHESTRATOR                                        │
  │                                                      │
  │  content-scan                                        │
  │    → content-ideate  (con format_potential por idea) │
  │      → content-draft × N (paralelo: idea × formato) │
  │        → content-publish  (final/ por formato)       │
  │          → content-image  (opcional: briefs V4)      │
  └──────────────────────────────────────────────────────┘
```

## Comandos principales

| Comando | Descripción |
|---------|-------------|
| `/content-init` | Setup inicial: repos, creator core, modos, plataformas, recipes |
| `/content-profile` | Edita secciones del config sin re-inicializar |
| `/content-new [cycle]` | Inicia un ciclo completo (scan → ideate → draft → publish) |
| `/content-continue [cycle]` | Retoma la próxima fase pendiente |
| `/content-ff [cycle]` | Fast-forward: corre todas las fases restantes sin pausas |
| `/content-image [cycle]` | Genera briefs de imagen para posts publicados (V4) |

## Flujo recomendado de desarrollo

1. Hacé cambios en este workspace.
2. Versioná con git en este workspace.
3. Cuando quieras que los cambios sean efectivos en Opencode, corré:

```bash
make sync-to
```

Esto copia los archivos fuente hacia `/home/lab/.config/opencode/`.

Para traer cambios hechos directamente en Opencode de vuelta al workspace:

```bash
make sync-from
```

## Scripts de sync

- `scripts/sync-to-opencode.sh` — copia este workspace hacia `/home/lab/.config/opencode`
- `scripts/sync-from-opencode.sh` — trae cambios desde `/home/lab/.config/opencode` a este workspace

## Makefile

```bash
make sync-to     # workspace → opencode (para probar cambios)
make sync-from   # opencode → workspace (para traer cambios externos)
make status      # muestra diferencias entre workspace y opencode
```

## Nota

Este workspace NO está sincronizado automáticamente con `/home/lab/.config/opencode`.
Es el espacio de evolución y versionado. La copia a opencode se hace **siempre a mano** con `make sync-to`.

**Regla de oro**: editar siempre los archivos de este workspace, nunca los instalados directamente.

## Documentación

Ver `opencode/docs/content-workflow/` para la documentación completa:

- `00-overview.md` — visión general del pipeline y schema versions
- `01-schema.md` — schema completo del config (V2/V3/V4)
- `02-recipes.md` — recipes de contenido y modos
- `03-commands.md` — referencia de comandos y flags
- `04-agent-flow.md` — flujo de agentes y topic keys de engram
- `05-troubleshooting.md` — problemas comunes y soluciones
