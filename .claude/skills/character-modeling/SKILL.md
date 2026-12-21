---
name: character-modeling
description: Crear un personaje nuevo (humano, rana o rata) con el kit de personajes a partir de una ficha. Usar para personajes nuevos con ID propio (chr-).
---

# character-modeling

## Objetivo
Crear un personaje nuevo, coherente con la biblia visual, como una ficha del catálogo sobre el kit compartido.

## Cuándo utilizarla
- Personaje nuevo con identidad propia (protagonista, NPC único).
- Rehacer un personaje desde su referencia.
- No usar para variantes de una familia existente (→ `character-variation`) ni para una especie nueva (→ `anthropomorphic-species`).

## Archivos que puede modificar
- `scripts/kit/character_catalog.gd` (ficha nueva)
- `asset-library/characters/chr-<nombre>-NN/` (nuevo)
- `scripts/kit/character_kit.gd`, `character_heads.gd`, `character_props.gd` solo si falta una prenda, peinado o accesorio (como opción reutilizable)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `3d-asset-manager`, `visual-quality-assurance`, `asset-integration`.
- Docs: `docs/ART_DIRECTION.md` (Personajes), `docs/CHARACTER_PIPELINE.md`, `docs/MODELING_GUIDELINES.md`.

## Procedimiento
1. Leer la referencia (`referencias/personajes/`) y escribir en una frase **quién es** (actitud).
2. `python3 tools/asset_pipeline/assetctl.py search <texto>`: confirmar que no existe ni es una variante.
3. Escribir la ficha en `character_catalog.gd` (tabla de claves en `docs/CHARACTER_PIPELINE.md`): especie, `scale`, piel, `build`, `head`, `top`, `bottom`, `shoes`, `props`, `extras`.
4. `python3 tools/asset_pipeline/assetctl.py new characters chr-<nombre>-01 --name "…"`; generador = `CK.build(KC.merge(CC.FICHA, params))` como `chr-bernardo-01`.
5. Render y mirar: frente, `--yaw=200`, `--view=head`, `--anim=walk --t=0.2`, `--anim=drive_sit --t=0.5`.
6. Corregir en la ficha hasta que silueta, cara y colores cumplan la biblia.
7. `python3 tools/asset_pipeline/assetctl.py export <id>`, `qa <id>`, `validate <id>`, `baseline <id>`.
8. `asset.md` (quién es, decisiones), `docs/CHANGELOG.md`, `python3 tools/asset_pipeline/assetctl.py catalog`.

## Convenciones técnicas
- Estatura con `scale` (no mover articulaciones).
- 3–5 colores; bordes en tono más oscuro; un accesorio que cuente quién es.
- Frente +Z; pies en y = 0; jerarquía `Raíz/Scale/Skeleton3D/Body`.

## Restricciones
- No escribir geometría en el generador del asset.
- No modificar `rig-humanoid-01`.
- No copiar la referencia literalmente: traducirla al estilo.
- Jugables: sentado ≤ 1,45 m.

## Validaciones (revisión visual)
- Silueta reconocible en pequeño.
- Rasgos de la cara legibles a 10 m.
- Sin huecos ni cruces en frente, perfil y espalda.
- Camina, golpea y se sienta sin deformaciones raras.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` · `python3 tools/asset_pipeline/assetctl.py validate <id>` · `python3 tools/asset_pipeline/assetctl.py regress` · si es jugable: `$GODOT --path . -- --capture=<tag>` (62/62).

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- `qa.json` sin errores; `validate` sin errores.
- Triángulos ≤ 6 500 y ≤ 3 superficies.
- Imágenes de revisión miradas y coherentes con `docs/art/`.
- Documentado y en el catálogo.

## Ejemplos de uso
- «Crea a la señora del kiosco»: ficha humana, `top: cardigan`, `props: [coffee]`, `head.lid: 0.3`.
- «Crea un guardia rana»: `species: frog`, `top: shirt` oscuro, `extras: [lanyard]`.
