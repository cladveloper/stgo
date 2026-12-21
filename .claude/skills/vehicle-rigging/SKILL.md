---
name: vehicle-rigging
description: Preparar y verificar la estructura de nodos de un vehículo para el sistema de conducción: ruedas, ejes, luces, asiento, puerta, colisiones. Usar al crear o cambiar vehículos y cuando un vehículo no se conduce bien.
---

# vehicle-rigging

## Objetivo
Que modelo, colisiones y física de cada vehículo salgan de la misma ficha y cumplan el contrato de conducción.

## Cuándo utilizarla
- Vehículo nuevo o con medidas cambiadas.
- Ruedas que flotan o se hunden, conductor que atraviesa el techo, auto que choca con aire.

## Archivos que puede modificar
- `scripts/kit/vehicle_kit.gd` (`_wheels`, `_lights`, `collision_boxes`)
- `scripts/vehicles/vehicle_presets.gd` (`from_catalog`)
- `scripts/vehicles/vehicle.gd`, `vehicle_effects.gd` (con cuidado: sistema probado)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `vehicle-modeling`, `vehicle-animation`.
- Docs: `docs/VEHICLE_PIPELINE.md` (Contrato), `docs/systems/VEHICLES.md`.

## Procedimiento
1. Leer la tabla del contrato en `docs/VEHICLE_PIPELINE.md`.
2. `python3 tools/asset_pipeline/assetctl.py qa <id>`: reporta cada incumplimiento (nodos, radios, simetría, luces, altura, colisiones).
3. Asiento: `seat [x, alto del cojín, z]` en la ficha; los pies del conductor van 0,14 m más abajo; exigir ≥ 1,45 m hasta el techo.
4. Colisiones: `VK.collision_boxes(ficha)`; ajustar ahí si la forma no calza (pickup, bus).
5. Física: `from_catalog` copia radio, ejes, asiento y puerta, y escala suspensión y frenos con la masa; afinar en el preset.
6. Probar conducido y con `--capture=<tag> --tests=vehicles`.

## Convenciones técnicas
- `Wheel_FL/FR/RL/RR` + `Spin`; `WheelExtra_*` para ejes sin física.
- `Headlights`, `BrakeLights`, `Lightbar`, `PlateFront`, `PlateRear`.
- +X = izquierda (conductor).

## Restricciones
- No renombrar nodos del contrato sin actualizar `vehicle_effects.gd`, `asset_qa.gd` y la documentación.
- No duplicar medidas entre ficha y preset.

## Validaciones (revisión visual)
- Las ruedas apoyan en el suelo y giran sobre su eje.
- El conductor queda sentado dentro, visible por los vidrios.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa` · `python3 tools/asset_pipeline/assetctl.py drive` · `$GODOT --path . -- --capture=<tag> --tests=vehicles`.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- QA sin errores; V1–V14 pasan.

## Ejemplos de uso
- «El conductor atraviesa el techo del cupé»: bajar `seat[1]` o subir `roof_y` hasta pasar el chequeo de altura.
