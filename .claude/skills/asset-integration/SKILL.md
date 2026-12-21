---
name: asset-integration
description: Poner assets en el juego: personajes jugables, NPC, mobs, vehículos conducibles y objetos del mundo. Usar después de crear o cambiar un asset que debe aparecer o usarse en el juego.
---

# asset-integration

## Objetivo
Conectar un asset terminado con los sistemas del juego sin romper compatibilidad.

## Cuándo utilizarla
- Nuevo personaje jugable, NPC o mob.
- Nuevo vehículo en el mundo.
- Reemplazar el modelo de algo existente.

## Archivos que puede modificar
- `scripts/main.gd` (`_spawn_npcs`, `_spawn_vehicles`, `spawn_vehicle`, `spawn_rat`)
- `scripts/player.gd` (`PLAYABLES`, `PLAYABLE_NAMES`)
- `scripts/npc/*`
- `scripts/vehicles/vehicle_presets.gd`

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `3d-asset-manager`, `world-builder`, `asset-regression-testing`.
- Docs: `docs/ARCHITECTURE.md`, `docs/WORLD_DESIGN.md`, `docs/CHARACTER_PIPELINE.md` y `docs/VEHICLE_PIPELINE.md` (Integración).

## Procedimiento
1. Confirmar que el asset pasó `qa` y `validate`. `python3 tools/asset_pipeline/assetctl.py where <id>` para ver usos actuales.
2. Personaje jugable: agregar generador y nombre a `PLAYABLES` / `PLAYABLE_NAMES` (al final; el orden lo usan las pruebas P1–P2).
3. NPC o mob: `Clase.new()` + `setup(Generador.build({…}), alto, radio)` con el alto real del personaje (`qa.json` → `height`).
4. Vehículo: preset + `spawn_vehicle(preset, posición, giro, nombre)`; dejar libre la franja z = 58 y la plaza frente a la iglesia.
5. Referenciar con `preload("res://asset-library/…/generator.gd")` en constantes; sin `class_name`.
6. Pruebas de juego completas y mirar `screenshots/<tag>_*.png`.
7. Actualizar `docs/WORLD_DESIGN.md` y `CHANGELOG.md`.

## Convenciones técnicas
- El controlador decide estados; el modelo solo se muestra.
- Cápsula de colisión acorde al alto del personaje.

## Restricciones
- No romper `preload` existentes (revisar con `where`).
- No cambiar el orden de `PLAYABLES` ni de las variantes de familias.
- No reemplazar sistemas que funcionan.

## Validaciones (revisión visual)
- El asset aparece, se mueve y se usa como se espera, visto en una captura del juego.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`$GODOT --path . -- --capture=<tag>` (62/62) · `python3 tools/asset_pipeline/assetctl.py validate` (referencias sin romper).

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- 62/62 pruebas de juego.
- Sin referencias rotas.
- FPS sin caída relevante.

## Ejemplos de uso
- «Pon el bus eléctrico en la plaza»: `spawn_vehicle(VehiclePresets.bus("electric", 3), …)`.
- «Que Eloísa parta como jugadora»: `-- --character=1` o reordenar con cuidado de las pruebas.
