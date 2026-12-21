---
name: material-creation
description: Definir o cambiar materiales, colores y acabados de personajes, vehículos y props dentro del sistema de pintura por vértice. Usar para paletas, acabados y efectos de superficie.
---

# material-creation

## Objetivo
Resolver cualquier superficie con el material compartido y color de vértice, manteniendo un draw call por cuerpo.

## Cuándo utilizarla
- Nuevo color o paleta.
- Nuevo tipo de superficie (cuero, metal, vidrio, emisivo).
- Desgaste o suciedad.

## Archivos que puede modificar
- `scripts/kit/kit_common.gd` (`tones`, `PAINT`, `FLAT`, `emissive`)
- `scripts/mesh/mesh_kit.gd` (`painted`)
- `scripts/kit/vehicle_kit.gd` (`glass`)
- Fichas de los catálogos

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `texture-pipeline`, `asset-optimization`.
- Docs: `docs/MATERIALS_AND_TEXTURES.md`, `docs/ART_DIRECTION.md` (Color y materiales).

## Procedimiento
1. Intentar primero con **color**: un valor en la ficha y la tríada automática de `KC.tones`.
2. Ajustar el degradado con `shade` por anillo y las opciones `paint`, `top_light`, `under_dark`, `cap_shade`.
3. Solo si hace falta otra respuesta a la luz (vidrio, emisivo): material aparte, cacheado, y contar el draw call extra.
4. Render con `--light=studio` y `--light=game`: debe funcionar con ambas.
5. `python3 tools/asset_pipeline/assetctl.py qa` (superficies dentro del presupuesto) y `regress`.

## Convenciones técnicas
- Mate: rugosidad 0,85–0,9, metal 0.
- Negros nunca `#000`; mínimo `#17161a`.
- Emisivos solo para lo que emite luz.

## Restricciones
- No crear un material por color.
- No cambiar `MK.painted()` sin revisar todos los assets (lo comparten todos).
- No cambiar la paleta de la biblia sin autorización.

## Validaciones (revisión visual)
- Las facetas se leen en colores claros y oscuros.
- El asset no se ve plástico ni lavado con la luz del juego.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` · `python3 tools/asset_pipeline/assetctl.py validate <id>` · `python3 tools/asset_pipeline/assetctl.py regress`

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Personaje ≤ 3 superficies; vehículo ≤ 40.
- Documentado en `docs/MATERIALS_AND_TEXTURES.md` si es un tipo de superficie nuevo.

## Ejemplos de uso
- «Que el cuero brille un poco»: variante de `painted()` con rugosidad 0,6 solo si el usuario acepta el draw call extra.
