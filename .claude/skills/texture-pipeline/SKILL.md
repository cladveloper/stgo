---
name: texture-pipeline
description: Política y procedimiento para texturas y textos: hoy el juego no usa texturas; los textos son Label3D. Usar cuando se pida un logo, una textura, un estampado o un rótulo.
---

# texture-pipeline

## Objetivo
Resolver logos, rótulos y estampados sin texturas siempre que se pueda, y agregar una textura solo de forma controlada.

## Cuándo utilizarla
- Rótulo, patente, letrero o número.
- Logo o estampado.
- Pedido explícito de una textura.

## Archivos que puede modificar
- `scripts/kit/vehicle_kit.gd` (`label`)
- `scripts/kit/character_kit.gd` (patrones: `argyle`, `dots`)
- `tools/godot/asset_qa.gd` (límite de textura)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `material-creation`, `asset-optimization`.
- Docs: `docs/MATERIALS_AND_TEXTURES.md` (Texturas).

## Procedimiento
1. Texto → `VK.label(root, texto, posición, cara, alto, color)` (o la clave `labels` de la ficha). Verificar que no quede espejado ni tapado.
2. Figura simple (escudo, estampado, franja) → geometría plana: `KC.disc`, `KC.box`, `KC.seg`, o un `pattern` en el kit.
3. Solo si nada de lo anterior sirve y el usuario lo autoriza: textura única ≤ 1024 px por asset, en la carpeta `source/` del asset, declarada en `source.files`, con UV generados por código.
4. `python3 tools/asset_pipeline/assetctl.py qa`: falla si alguna textura supera 1024 px.

## Convenciones técnicas
- Tipografía: la de Godot por defecto; alto en metros.
- Colores de rótulos desde la ficha.

## Restricciones
- No usar imágenes de marcas reales sin autorización.
- No hornear luz en texturas.
- No usar servicios externos para generar texturas sin autorización.

## Validaciones (revisión visual)
- Legible a la distancia de juego.
- Derecho y centrado en su superficie.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` · revisión visual de ambos lados del vehículo.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Sin texturas nuevas, o una sola ≤ 1024 px autorizada y documentada.

## Ejemplos de uso
- «Ponle el número de unidad en el techo»: entrada en `labels` con cara `top`.
- «Polera con rayas»: nuevo `pattern` en `_torso`.
