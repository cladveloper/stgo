---
name: animation-retargeting
description: Adaptar animaciones externas (KayKit; otras con cambios) al rig humanoide del juego con tools/godot/retarget_kaykit.gd, que convierte y verifica el resultado. Usar cuando se pida reutilizar clips que no se generan por código.
---

# animation-retargeting

## Objetivo
Traer clips externos a la biblioteca compartida respetando nombres de huesos, pistas y lenguaje de movimiento.

## Cuándo utilizarla
- El usuario entrega o autoriza un clip externo.
- Se necesita un movimiento difícil de escribir a mano (baile, acrobacia).

## Archivos que puede modificar
- `tools/` (script de conversión nuevo)
- `asset-library/animations/<anim-nuevo>/` o la biblioteca existente
- `scripts/character/character_animator.gd`

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `character-animation`, `character-rigging`, `3d-asset-manager`.
- Docs: `docs/ANIMATION_PIPELINE.md`, `docs/research/KAYKIT_STUDY.md` §3–4 (esqueleto de 41 huesos de KayKit, clips a 30 fps in-place).

## Procedimiento
0. Herramienta: `$GODOT --headless --path . --script tools/godot/retarget_kaykit.gd -- --glb=… --clips=Origen:destino,… --out=….tres` (`--list` muestra los clips). Hace los pasos 2 a 5 y se verifica sola; ver `docs/ANIMATION_PIPELINE.md`.
1. Verificar licencia (CC0 o equivalente) y guardarla junto al clip. Sin servicios pagos ni descargas no autorizadas.
2. Cargar el GLB/FBX con `GLTFDocument` (como hace `tools/godot/studio.gd --glb=`) y listar huesos y clips.
3. Mapear huesos al rig: tabla origen → destino (p. ej. KayKit `upperarm.l` → `LeftUpperArm`, `lowerleg.r` → `RightLowerLeg`); descartar huesos de control/IK.
4. Convertir cada pista de rotación al espacio de reposo del rig destino (las poses de reposo difieren: KayKit está en T, el rig del juego con brazos colgando) y reescalar la posición de `Hips` a 0,92.
5. Remuestrear a las pistas estándar (17 rotaciones + posición de `Hips`) para que los crossfades no dejen huesos colgando.
6. El clip queda disponible solo (`scripts/character/animation_set.gd` une las bibliotecas y el animador lo registra como acción). Revisarlo en el estudio en 3 personajes (`--anim=kk_<clip>`).
7. `python3 tools/asset_pipeline/assetctl.py qa` y pruebas de juego.

## Convenciones técnicas
- Clips in-place (sin root motion).
- Mismos nombres de pista que los clips procedurales.

## Restricciones
- Probado solo con el esqueleto de KayKit (`Mage.glb`, 4 clips, error máximo 10,2°). Otro esqueleto necesita su tabla `MAP` y, si su reposo no es una T, otra corrección de brazos. Clips con desplazamiento de raíz no se han probado.
- La herramienta falla si la dirección de brazos o piernas se desvía más de 12° del original: no subir la tolerancia para que pase.
- No importar clips con licencia dudosa.

## Validaciones (revisión visual)
- El clip se ve igual que el original en intención.
- Sin brazos torcidos por diferencia de pose de reposo.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa` · pruebas de juego.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Un clip convertido, revisado en imagen y pasando QA antes de escalar.
- Licencia y procedencia documentadas en `asset.md`.

## Ejemplos de uso
- «Usa el `Sit_Chair_Idle` de KayKit»: mapear 20 huesos deformantes, convertir reposo, comparar con `drive_sit`.
