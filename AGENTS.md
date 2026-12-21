# AGENTS.md — Reglas para agentes de IA (Claude Code, Codex y otros)

Proyecto: **Santiago Open World** (`Stgo Low Poly` en `project.godot`). Juego low poly en Godot 4.3 (renderer Mobile) ambientado en Santiago de Chile. Todo el contenido 3D es **procedural** (GDScript): personajes y vehículos son *fichas* de datos que los *kits* de `scripts/kit/` convierten en geometría; se versionan como assets en `asset-library/`.

**Si es tu primera vez aquí, lee [docs/AGENT_ONBOARDING.md](docs/AGENT_ONBOARDING.md).** Índice de la documentación: [docs/README.md](docs/README.md).

## Reglas obligatorias

1. **Leer antes de implementar**: `docs/AGENT_WORKFLOW.md`, `docs/ART_DIRECTION.md` y el pipeline de la tarea (`CHARACTER_PIPELINE`, `VEHICLE_PIPELINE`, `ANIMATION_PIPELINE`), más la skill correspondiente.
2. **Buscar en la biblioteca antes de generar**: `python3 tools/asset_pipeline/assetctl.py search <texto>` o `docs/ASSET_CATALOG.md`.
3. **Reutilizar**: un asset nuevo es una ficha en un catálogo; la geometría nueva va al kit como opción reutilizable. No hay geometría en los generadores de personajes y vehículos.
4. **No recrear** un asset existente sin justificarlo por escrito en su `asset.md`.
5. **No modificar assets ajenos** a la tarea. Un cambio en un kit afecta a todos: correr la regresión completa.
6. **No cambiar la dirección de arte** (`docs/ART_DIRECTION.md`) sin autorización explícita del usuario.
7. **No reemplazar sistemas que funcionan** (controlador, cámara, iluminación, conducción, rig) si no es necesario.
8. **Preservar la compatibilidad**: los `preload` hacia `res://asset-library/...` no se rompen (`assetctl.py where <id>`); el orden de variantes y de personajes jugables no cambia.
9. **Mirar lo que se construye**: render con `tools/qa/studio.sh` y abrir la imagen antes de dar algo por terminado.
10. **Probar**: `assetctl.py qa`, `validate`, `regress` y, si corresponde, las pruebas de juego (`--capture`). Un asset no está terminado si no pasa ([docs/ASSET_QUALITY_STANDARDS.md](docs/ASSET_QUALITY_STANDARDS.md)).
11. **Documentar**: `asset.md`, el documento del procedimiento si cambió, `docs/CHANGELOG.md` y `assetctl.py catalog`.
12. **No editar a mano lo generado**: `registry.json`/`registry.js`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.
13. **No afirmar sin probar**: decir explícitamente qué no se verificó.

Assets `approved`: nunca sobrescribir en silencio; `assetctl.py bump` ([docs/ASSET_PIPELINE.md](docs/ASSET_PIPELINE.md)).

## Skills

Viven en `.claude/skills/<nombre>/SKILL.md` (Codex: mismo contenido vía `.agents/skills/`). Tabla "pedido → skill" en [docs/AGENT_WORKFLOW.md](docs/AGENT_WORKFLOW.md). Si una tarea toca varias áreas, usar todas las skills relevantes.

| Skill | Cuándo |
|---|---|
| `3d-asset-manager` | Buscar, registrar, versionar, aprobar o deprecar cualquier asset. Base de las demás. |
| `character-modeling` | Personaje nuevo (`chr-`). |
| `character-variation` | Variantes de una familia; cambiar ropa, colores, accesorios. |
| `anthropomorphic-species` | Cráneo, ojos, rasgos y expresiones de una especie; especie nueva. |
| `character-rigging` | Esqueleto compartido, pesos, deformaciones. |
| `character-animation` | Clips nuevos o modificados y su conexión al juego. |
| `animation-retargeting` | Clips externos al rig del juego (flujo aún no probado). |
| `vehicle-modeling` | Carrocería nueva o cambio de proporciones (`veh-`). |
| `vehicle-variation` | Versiones: pintura, equipamiento, rótulos, recorridos. |
| `vehicle-rigging` | Ruedas, luces, asiento, colisiones: contrato de conducción. |
| `vehicle-animation` | Partes móviles y luces ligadas a la física. |
| `material-creation` | Colores, acabados, superficies (pintura por vértice). |
| `texture-pipeline` | Rótulos, logos, estampados; política de texturas. |
| `asset-optimization` | Triángulos, draw calls, rendimiento. |
| `asset-integration` | Poner assets en el juego (jugables, NPC, vehículos). |
| `visual-quality-assurance` | Revisión visual contra la biblia. |
| `asset-regression-testing` | Detectar cambios no intencionales. |
| `building-creator`, `environment-creator`, `prop-creator` | Edificios, vegetación y cielo, props y mobiliario. |
| `lighting-creator` | Perfiles de iluminación y look global. |
| `world-builder` | Componer el mundo en `scripts/main.gd`. |
| `enemy-design` | Enemigos: armas, tipos, habilidades y su comportamiento. |

## Comandos clave

```sh
export GODOT=/ruta/a/Godot.app/Contents/MacOS/Godot       # Godot 4.3 (por defecto: ~/Applications/Godot_4.3.app)
assetctl() { python3 tools/asset_pipeline/assetctl.py "$@"; }   # atajo (bash y zsh)
assetctl search rana | show <id> | where <id>                   # consultar
assetctl new <categoría> <id> --name "…"                        # crear
assetctl export [<id>…]                                         # GLB + previews + stats (Godot)
assetctl qa [<id>…]                                             # control de calidad → qa.json
assetctl validate [<id>…]                                       # validación de biblioteca
assetctl regress | baseline <id>                                # regresión
assetctl drive                                                  # conducir los 11 vehículos
assetctl catalog                                                # docs/ASSET_CATALOG.md
tools/qa/studio.sh <png> --asset=<id> [opciones]          # render de inspección
tools/qa/contact_sheets.sh                                # hojas de contacto (docs/art/)
tools/qa/check_scripts.sh [archivos]                      # sintaxis de los .gd, sin ventana
tools/qa/capture.sh <tag>                                 # 87 pruebas de juego + FPS + capturas
tools/asset-studio/serve.sh                               # galería en http://localhost:8765
```

Correr **una sola instancia de Godot a la vez**: usar siempre estas herramientas (toman un candado y hacen fila) y no llamar a Godot directamente. Si hay más de una sesión trabajando, coordinar qué archivos toca cada una y editar los compartidos con reemplazos puntuales, nunca reescribiéndolos.

## Convenciones mínimas

- IDs: `<prefijo>-<nombre>-<NN>` en kebab-case ([docs/NAMING_CONVENTIONS.md](docs/NAMING_CONVENTIONS.md)).
- Metros, Y arriba, **frente hacia +Z**, pivote en el centro de la base (y = 0). Vehículos: conductor a la izquierda (+X).
- Código y comentarios: seguir el estilo existente (GDScript con tabs, español, `preload` en constantes, sin `class_name`).
- Páginas, galerías e informes: HTML local en el repositorio; no se publica nada sin que el usuario lo pida.
