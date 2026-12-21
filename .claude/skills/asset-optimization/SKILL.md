---
name: asset-optimization
description: Medir y reducir el costo de assets y escenas: triángulos, draw calls, materiales, peso. Usar cuando algo supera el presupuesto o baja el rendimiento.
---

# asset-optimization

## Objetivo
Mantener el juego fluido en una MacBook Air M1 sin sacrificar la silueta.

## Cuándo utilizarla
- QA reporta presupuesto superado.
- Bajan los FPS o suben los draw calls.
- Antes de llenar el mundo de instancias.

## Archivos que puede modificar
- Kits (`scripts/kit/*`): lados y cantidad de piezas
- `scripts/lowpoly.gd` (`bake`)
- `scripts/main.gd` (instancias)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `material-creation`, `asset-regression-testing`.
- Docs: `docs/PERFORMANCE.md`, `docs/ASSET_QUALITY_STANDARDS.md` (Presupuestos).

## Procedimiento
1. Medir antes: `qa.json` del asset (triángulos, superficies, nodos) y `$GODOT --path . -- --capture=antes` (FPS, ms de GPU, draw calls).
2. Draw calls primero: unir piezas en una malla por material (`KC.static_mesh`, `Rig.skinned_mesh`, `LP.bake`); evitar materiales por color.
3. Triángulos después: bajar lados en piezas chicas o lejanas (detalles 4–6, cuerpo 8–10), nunca en la silueta de la cabeza.
4. Instancias repetidas: compartir la malla (como `VK.wheel_mesh`, cacheada).
5. Medir después con el equipo en el mismo estado térmico; comparar.
6. `python3 tools/asset_pipeline/assetctl.py qa`, `regress` (los triángulos cambiaron: aceptar con `baseline`).

## Convenciones técnicas
- El cuello de botella medido es la GPU, no el CPU: priorizar sombras, relleno y draw calls.
- Reportar siempre antes/después con números.

## Restricciones
- No optimizar sin medir.
- No degradar la silueta ni la cara.
- No desactivar sombras ni cambiar el preset de luz sin la skill `lighting-creator`.

## Validaciones (revisión visual)
- A la distancia de juego no se nota la reducción.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa` · `$GODOT --path . -- --capture=<tag>` (FPS y draw calls en `screenshots/<tag>_fps.txt`).

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Dentro del presupuesto.
- Sin caída de FPS mayor al ruido entre corridas (≈ 5 %).

## Ejemplos de uso
- «Hay 40 ranas y va lento»: malla compartida por variante y menos lados en props.
