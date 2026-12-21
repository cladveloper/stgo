---
name: vehicle-variation
description: Crear versiones de vehículos existentes: pintura, zonas de color, equipamiento, rótulos, patentes, recorridos. Usar para 'otro taxi', 'otra patrulla', 'bus de otro recorrido'.
---

# vehicle-variation

## Objetivo
Variar vehículos con datos, sin crear carrocerías nuevas.

## Cuándo utilizarla
- Nueva versión sobre una carrocería de `BASE`.
- Cambiar colores, rótulos, patente, equipamiento o recorrido.

## Archivos que puede modificar
- `scripts/kit/vehicle_catalog.gd` (`spec()`, `_taxi`, `_police`, `_bus`, `ROUTES`)
- `asset-library/vehicles/` si la versión merece ID propio
- `scripts/vehicles/vehicle_presets.gd`

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `3d-asset-manager`, `asset-regression-testing`.
- Docs: `docs/VEHICLE_PIPELINE.md` (Pintura, Equipamiento, Señalética).

## Procedimiento
1. Elegir la carrocería base y la familia (`_taxi`, `_police`, `_bus`) o componer con `KC.merge(BASE.x, {…})`.
2. Definir `paint` (`body`, `roof`, `zones`, `stripe`), `features`, `plate`, `labels`.
3. Si es un asset con ID propio: carpeta nueva y generador con `key()`. Si es un parámetro (recorrido de bus, color): usar `params`.
4. Render 3/4 delantero y trasero; revisar que los textos queden derechos, legibles y sobre el fondo correcto.
5. `python3 tools/asset_pipeline/assetctl.py export`, `qa`, `regress`, `baseline`.
6. Preset de física si se va a conducir.

## Convenciones técnicas
- Patentes chilenas: `AB·CD·12`, antiguas `AB·12·34`, Carabineros `RP-0000` / `AP-0000`.
- Recorridos Red en `ROUTES`.

## Restricciones
- No duplicar una carrocería para cambiarle el color.
- Marcas e instituciones reales solo las autorizadas por el usuario (Red, Carabineros, taxi).

## Validaciones (revisión visual)
- La versión se distingue de sus hermanas a primera vista.
- Rótulos correctos y legibles.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` · `python3 tools/asset_pipeline/assetctl.py validate <id>` · `python3 tools/asset_pipeline/assetctl.py regress`

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- QA sin errores; `regress` solo muestra lo esperado.

## Ejemplos de uso
- «Crea un nuevo vehículo policial»: `_police(BASE.sedan_midsize, "CarabinerosSedanMediano", "RP-3301")`.
- «Agrega el recorrido 210»: una entrada en `ROUTES`.
