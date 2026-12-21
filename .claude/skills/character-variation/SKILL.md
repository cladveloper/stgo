---
name: character-variation
description: Crear variantes de personajes existentes o cambiarles ropa, colores, accesorios o contextura editando fichas. Usar para 'agrega N ranas', 'cambia el uniforme', 'otra versión de'.
---

# character-variation

## Objetivo
Producir variaciones con carácter propio sin tocar el kit: solo datos.

## Cuándo utilizarla
- Agregar variantes a una familia (`FROGS`, `RATS`).
- Cambiar vestuario, colores, accesorios o contextura de un personaje.
- No usar si hace falta una prenda o rasgo que el kit no tiene (→ `character-modeling` / `anthropomorphic-species`).

## Archivos que puede modificar
- `scripts/kit/character_catalog.gd`
- `VARIANT_COUNT` en el generador de la familia
- `FROG_VARIANTS` / `RAT_VARIANTS` en `scripts/main.gd` si deben aparecer en el mundo

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `3d-asset-manager`, `asset-regression-testing`, `visual-quality-assurance`.
- Docs: `docs/CHARACTER_PIPELINE.md` (La ficha, Recetas).

## Procedimiento
1. `python3 tools/asset_pipeline/assetctl.py where <id>` para saber qué usa el asset; si está `approved`: `python3 tools/asset_pipeline/assetctl.py bump <id> --minor`.
2. Agregar o editar fichas. Cada variante lleva un comentario con **quién es**.
3. Regla de diferencia: cada variante cambia al menos tres de silueta (`scale`, `build`), piel, prenda superior, accesorio, expresión (`lid`, `brow`, `mouth`).
4. Subir `VARIANT_COUNT` si creció la familia y nombrar la variante nueva al final de `variants` en `manifest.json` (`index`, `name`, `title`, `description`); `validate` da error si no coinciden.
5. Render de la familia completa (`--variants=0-N`) y de cada cara (`--view=head`). Mirar que ninguna se confunda con otra.
6. `python3 tools/asset_pipeline/assetctl.py export <id>`, `qa <id>`, `regress` (revisar que solo cambió lo esperado), `baseline <id>`.
7. Actualizar `asset.md`, `CHANGELOG.md`, `catalog` y `tools/qa/contact_sheets.sh` si cambió el rango de variantes.

## Convenciones técnicas
- Índices estables: no reordenar variantes existentes (el mundo y las pruebas las referencian por número).
- Ranas 0–4 hombres, 5–9 mujeres; ratas 0–4 mujeres, 5–9 hombres; las nuevas van al final.

## Restricciones
- No tocar el kit.
- No cambiar fichas ajenas al pedido.

## Validaciones (revisión visual)
- La familia se lee como familia (misma especie y calidad) y cada miembro como individuo.
- Colores dentro de la paleta de la biblia.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` · `python3 tools/asset_pipeline/assetctl.py validate <id>` · `python3 tools/asset_pipeline/assetctl.py regress` (la QA revisa variante por variante).

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Todas las variantes pasan QA.
- `regress` solo muestra las variantes tocadas.
- Hoja de contacto actualizada y mirada.

## Ejemplos de uso
- «Agrega cinco ranas»: 5 fichas al final de `FROGS`, `VARIANT_COUNT := 15`.
- «Cambia el polerón de Bernardo a azul»: `BERNARDO.top.color`.
