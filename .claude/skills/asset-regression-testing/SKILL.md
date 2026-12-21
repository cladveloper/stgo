---
name: asset-regression-testing
description: Detectar cambios no intencionales en assets y en el juego tras modificar kits, fichas, animaciones o sistemas. Usar después de cualquier cambio compartido y antes de entregar.
---

# asset-regression-testing

## Objetivo
Garantizar que un cambio no rompió ni alteró lo que no debía.

## Cuándo utilizarla
- Después de tocar un kit, el rig, las animaciones, el exportador o un sistema del juego.
- Antes de entregar cualquier cambio.
- Al agregar un chequeo nuevo a la QA.

## Archivos que puede modificar
- `tools/qa/baseline.json` (solo vía `assetctl.py baseline`)
- `tools/godot/asset_qa.gd` (chequeos nuevos)
- `scripts/tools/capture.gd` (pruebas de juego nuevas)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `visual-quality-assurance`.
- Docs: `docs/TESTING_GUIDELINES.md`, `docs/ASSET_QUALITY_STANDARDS.md`.

## Procedimiento
1. `python3 tools/asset_pipeline/assetctl.py export` de los assets afectados (o todos) para refrescar `stats.json`.
2. `python3 tools/asset_pipeline/assetctl.py qa` (todos).
3. `python3 tools/asset_pipeline/assetctl.py validate`.
4. `python3 tools/asset_pipeline/assetctl.py regress`: leer **cada** diferencia. Esperada → `python3 tools/asset_pipeline/assetctl.py baseline <id>`. Inesperada → es un error: corregir.
5. `$GODOT --path . -- --capture=<tag>`: debe terminar en `gameplay: 62/62 PASS`; comparar FPS y draw calls con la corrida anterior.
6. `tools/qa/contact_sheets.sh` y comparar las hojas con las anteriores (git diff de imágenes o lado a lado).
7. Reportar números: assets revisados, errores, diferencias aceptadas, pruebas de juego, FPS.

## Convenciones técnicas
- Una sola instancia de Godot a la vez.
- La línea base se actualiza por asset, nunca en bloque para 'limpiar'.

## Restricciones
- No aceptar una diferencia que no se entiende.
- No borrar ni debilitar un chequeo para que pase.
- Un chequeo nuevo debe demostrar que falla cuando corresponde.

## Validaciones (revisión visual)
- Las hojas de contacto no muestran cambios fuera de lo pedido.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa` · `python3 tools/asset_pipeline/assetctl.py validate` · `python3 tools/asset_pipeline/assetctl.py regress` · `$GODOT --path . -- --capture=<tag>`.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- 0 errores de QA y de validación.
- `regress` sin cambios pendientes.
- 62/62 pruebas de juego.

## Ejemplos de uso
- «Cambié el grosor de las piernas en el kit»: `regress` debe listar todos los personajes con dimensiones nuevas; revisar, mirar hojas y aceptar.
