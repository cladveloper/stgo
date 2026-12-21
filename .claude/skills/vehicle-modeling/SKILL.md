---
name: vehicle-modeling
description: Crear un vehículo con carrocería nueva o cambiar proporciones de carrocerías con el kit de vehículos. Usar para modelos nuevos (veh-) y para cambios de forma.
---

# vehicle-modeling

## Objetivo
Crear vehículos de proporción real y silueta propia, listos para el sistema de conducción.

## Cuándo utilizarla
- Carrocería que no existe en `BASE` (furgón, moto, camión, otro bus).
- Cambiar proporciones de una o todas las carrocerías.
- No usar para repintar o equipar una carrocería existente (→ `vehicle-variation`).

## Archivos que puede modificar
- `scripts/kit/vehicle_catalog.gd` (`BASE`, `spec()`, `keys()`)
- `scripts/kit/vehicle_kit.gd` si falta un componente
- `asset-library/vehicles/veh-<tipo>-NN/` (nuevo)
- `scripts/vehicles/vehicle_presets.gd` (preset de física)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `3d-asset-manager`, `vehicle-rigging`, `visual-quality-assurance`, `asset-integration`.
- Docs: `docs/VEHICLE_PIPELINE.md`, `docs/ART_DIRECTION.md` (Vehículos).

## Procedimiento
1. Reunir medidas reales del modelo: largo, ancho, alto, distancia entre ejes, trocha, radio de rueda, altura de capó y cintura.
2. Ficha en `BASE` (tabla de claves en `docs/VEHICLE_PIPELINE.md`); clave en `spec()` y en `keys()`.
3. `python3 tools/asset_pipeline/assetctl.py new vehicles veh-<tipo>-01 --name "…"`; generador con `key()` y `VK.build(Catalog.spec(key(p), p))`.
4. Render 3/4 delantero, 3/4 trasero, lado y arriba (`--cam=34|34b|side|top --bg=light`). Mirar silueta, cabina y rótulos.
5. Preset en `vehicle_presets.gd` con `from_catalog(clave, nombre, masa)` y ajustes de motor, frenos y dirección.
6. `python3 tools/asset_pipeline/assetctl.py export <id>`, `qa <id>`, `validate`, `baseline <id>`.
7. Probarlo conducido: agregarlo a `cases` en `tools/godot/vehicle_drive_test.gd` y correr `assetctl.py drive`; si va al mundo, `spawn_vehicle` en `scripts/main.gd` y pruebas de juego.
8. Documentar.

## Convenciones técnicas
- Metros reales; origen en el suelo, centro entre ejes; frente +Z; conductor en +X.
- Silueta propia por modelo.
- Textos con `Label3D`.

## Restricciones
- No poner colisiones en el modelo.
- No cambiar medidas de la ficha sin revisar el preset (los presets leen de la ficha, pero masa y suspensión no).
- No ocupar la franja z = 58 del mundo.

## Validaciones (revisión visual)
- Se reconoce el tipo de vehículo solo por la silueta.
- Cabina con vidrio, techo y pilares coherentes; ruedas dentro de sus pasos.
- Identidad chilena correcta (colores, patente, rótulos).

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` · `python3 tools/asset_pipeline/assetctl.py validate <id>` · `python3 tools/asset_pipeline/assetctl.py regress` · `$GODOT --path . -- --capture=<tag>`.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- QA del contrato sin errores (ruedas, luces, altura, colisiones).
- ≤ 7 000 triángulos (bus ≤ 10 000).
- Conducido al menos una vez en el juego, o dicho explícitamente que no.

## Ejemplos de uso
- «Crea un furgón de Carabineros»: carrocería `van` en `BASE` + `_police(BASE.van, …)`.
- «Baja el techo de todos los sedanes»: `roof_y` en las tres fichas de sedán; verificar altura ≥ 1,45 m.
