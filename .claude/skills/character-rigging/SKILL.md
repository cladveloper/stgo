---
name: character-rigging
description: Trabajar el esqueleto compartido y el skinning de personajes: pesos por anillo, deformación de codos, rodillas y cintura, huesos. Usar ante deformaciones malas o cambios al rig.
---

# character-rigging

## Objetivo
Que todos los personajes deformen bien con el mismo esqueleto y las mismas animaciones.

## Cuándo utilizarla
- Una articulación se quiebra, se abre o estira mal.
- Una pieza flota o se queda atrás al animar.
- Cambios a `rig-humanoid-01` (excepcional).

## Archivos que puede modificar
- `scripts/kit/character_kit.gd` (tablas `rows` de `_legs`, `_arms`, huesos de `_torso`)
- `asset-library/characters/rig-humanoid-01/source/generator.gd` (solo con `bump --major` y justificación)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `character-animation`, `asset-regression-testing`.
- Docs: `docs/CHARACTER_PIPELINE.md` (Rig y skinning), `docs/research/KAYKIT_STUDY.md` §3.

## Procedimiento
1. Reproducir el problema: `tools/qa/studio.sh /tmp/r.png --asset=<id> --anim=<clip> --t=<s>` en la pose extrema (`crouch_idle`, `drive_sit`, `kick`, `punch_right`).
2. Pesos: cada fila de un loft indica su hueso o `[A, B, peso de B]`. La articulación va flanqueada por anillos 25 % / 50 % / 75 %.
3. Si una pieza rígida cruza una articulación: partirla o darle `ring_bones`.
4. Volver a renderizar las poses extremas en un personaje flaco, uno ancho y uno con abrigo.
5. `python3 tools/asset_pipeline/assetctl.py qa` (todos): pesos válidos, ningún hueso sin vértices, clips reproducibles, nada bajo el suelo.
6. Pruebas de juego.

## Convenciones técnicas
- 18 huesos con nombres de `SkeletonProfileHumanoid`; reposo de pie con brazos colgando; rotaciones de reposo nulas.
- Máximo 2 influencias por vértice.
- Cabeza, manos y accesorios: rígidos a su hueso.

## Restricciones
- No agregar ni renombrar huesos sin `bump --major` del rig y revisión de **todas** las animaciones.
- No mover articulaciones por personaje: la contextura va en `build`.

## Validaciones (revisión visual)
- Codos y rodillas doblan sin hueco ni pellizco visible.
- La cintura gira sin separar torso y cadera.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa` · `$GODOT --path . -- --capture=<tag>` (62/62).

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- QA sin errores de pesos ni de suelo en todos los personajes.
- Poses extremas revisadas en imagen.

## Ejemplos de uso
- «La rodilla se quiebra al agacharse»: ajustar los pesos de las filas 0,55 / 0,48 / 0,41 en `_legs`.
