# Onboarding para agentes

Para un agente que entra por primera vez a este repositorio. Quince minutos de lectura y ya puedes trabajar.

## 1. Qué es esto

**Santiago Open World**: juego low poly en tercera persona, Godot 4.3 (renderer Mobile), ambientado en Santiago de Chile. Todo el contenido 3D es **procedural en GDScript**: no hay archivos de modelos hechos a mano. Los personajes y vehículos se describen con *fichas* de datos que unos *kits* convierten en geometría.

## 2. Lee en este orden

1. `AGENTS.md` (raíz): reglas obligatorias y tabla de skills.
2. [ART_DIRECTION.md](ART_DIRECTION.md): la biblia visual. Mira también las imágenes de `docs/art/`.
3. [AGENT_WORKFLOW.md](AGENT_WORKFLOW.md): qué skill usar para cada pedido y el ciclo de trabajo.
4. El pipeline de tu tarea: [CHARACTER_PIPELINE.md](CHARACTER_PIPELINE.md), [VEHICLE_PIPELINE.md](VEHICLE_PIPELINE.md) o [ANIMATION_PIPELINE.md](ANIMATION_PIPELINE.md).
5. [TESTING_GUIDELINES.md](TESTING_GUIDELINES.md): cómo probar.
6. La skill de tu tarea en `.claude/skills/<nombre>/SKILL.md`.

Índice completo: [README.md](README.md).

## 3. Prepara el entorno

```sh
export GODOT=/ruta/a/Godot.app/Contents/MacOS/Godot     # Godot 4.3; si no la defines se usa ~/Applications/Godot_4.3.app
python3 tools/asset_pipeline/assetctl.py validate         # debe terminar sin errores
python3 tools/asset_pipeline/assetctl.py regress          # debe terminar sin cambios
```

Solo se necesita Python 3 (sin paquetes) y Godot. Si Godot no está en ninguna de las dos rutas, pídele la ruta al usuario.

## 4. Haz tu primer render

```sh
tools/qa/studio.sh /tmp/ranas.png --asset=chr-frog-office-01 --variants=0-9
tools/qa/studio.sh /tmp/patrulla.png --asset=veh-carabineros-suv-01 --cam=34 --bg=light
```

Abre las imágenes. Así vas a revisar todo lo que hagas.

## 5. Mapa del repositorio

```
AGENTS.md, CLAUDE.md        reglas para agentes
docs/                       documentación (índice: docs/README.md)
  art/                      hojas de contacto de la biblia visual (generadas)
  research/                 estudios (KayKit)
  systems/                  movimiento, combate, animación, vehículos
referencias/                imágenes originales del usuario (consulta)
asset-library/<cat>/<id>/   un asset: manifest.json, asset.md, source/generator.gd + generados (stats, qa, glb, previews)
scripts/
  kit/                      kits y catálogos de personajes y vehículos  ← casi todo el trabajo de arte ocurre aquí
  mesh/                     loft y atajos de malla
  character/, npc/, combat/, vehicles/, lighting/, sky/   sistemas del juego
  main.gd, player.gd        mundo y jugador
tools/
  asset_pipeline/assetctl.py   buscar, crear, versionar, exportar, validar, QA, regresión, catálogo
  godot/                    exportador, estudio de renders, control de calidad
  qa/                       scripts de render y línea base de regresión
  asset-studio/             galería web local
.claude/skills/             skills (procedimientos por tipo de tarea)
```

## 6. Los comandos que vas a usar

```sh
assetctl() { python3 tools/asset_pipeline/assetctl.py "$@"; }   # atajo (bash y zsh)
assetctl search rana            # buscar
assetctl show <id>              # ver manifiesto y medidas
assetctl where <id>             # dónde se usa
assetctl new <categoría> <id> --name "…"
assetctl export <id>            # GLB + previews + stats
assetctl qa <id>                # control de calidad → qa.json
assetctl validate <id>          # validación de biblioteca
assetctl regress                # comparar con la línea base
assetctl baseline <id>          # aceptar el estado actual
assetctl catalog                # regenerar docs/ASSET_CATALOG.md
tools/qa/studio.sh <png> --asset=<id> [opciones]     # render de inspección
tools/qa/capture.sh <tag>                             # pruebas de juego (87)
tools/qa/check_scripts.sh [archivos]                  # sintaxis, sin ventana
$GODOT --path .                                       # jugar
```

## 7. Cómo entregar

- Todas las pruebas de la tabla "Qué correr según el cambio" pasan, con sus números.
- Las imágenes de revisión existen y **las miraste**.
- `asset.md`, `CHANGELOG.md` y, si cambió un procedimiento, su documento, están al día.
- El resumen dice qué cambió, qué probaste, dónde mirar y qué **no** verificaste.

## 8. Errores típicos de un agente nuevo

- Escribir geometría en el generador de un asset (va en el kit; el asset es una ficha).
- Crear un asset paralelo en vez de una variante o una versión.
- Dar por bueno un render sin abrirlo.
- Correr dos Godot a la vez (cuelgues y pruebas de tiempo que fallan).
- Actualizar la línea base para "arreglar" una regresión sin entenderla.
- Editar `registry.json`, `stats.json` o `qa.json` a mano.
- Copiar la referencia al pie de la letra en vez de traducirla al estilo del juego.
