---
name: anthropomorphic-species
description: Crear o modificar especies antropomorfas (rana, rata u otra nueva): cráneo, ojos, rasgos, manos, expresiones. Usar para cambios que afectan a toda una especie.
---

# anthropomorphic-species

## Objetivo
Mantener un universo visual único: todas las especies comparten cuerpo, cuello, manos base y sistema de rasgos, y se distinguen por el cráneo.

## Cuándo utilizarla
- Mejorar ojos, boca o expresiones de una especie.
- Agregar un rasgo de especie (cresta, colmillos, otra forma de oreja).
- Agregar una especie nueva.

## Archivos que puede modificar
- `scripts/kit/character_heads.gd` (tablas `HUMAN`/`FROG`/`RAT`, `_human`/`_frog`/`_rat`, `HEAD_DEFAULTS`, `hand`, `tail`)
- `docs/ART_DIRECTION.md` (tabla de especies) solo con autorización si cambia el criterio

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `character-rigging`, `asset-regression-testing`, `visual-quality-assurance`.
- Docs: `docs/ART_DIRECTION.md` (Diferenciación entre especies, Rasgos faciales).

## Procedimiento
1. Leer cómo se construye una cara: cráneo por anillos; rasgos con `plate` (óvalos planos), `stroke` (trazos), `KC.seg` / `KC.disc`; `fz(tabla, x, y)` da la superficie del cráneo.
2. Nuevo rasgo o expresión: agregar un parámetro con valor por defecto en `HEAD_DEFAULTS` para que las fichas existentes no cambien.
3. Especie nueva: tabla de cráneo, función `_<especie>`, entrada en `HEAD_DEFAULTS`, rama en `build()`, manos en `hand()`.
4. Render de caras de **todas** las variantes de la especie (`--view=head --variants=0-9`) y de las tres especies juntas (`docs/art/especies.png`).
5. `python3 tools/asset_pipeline/assetctl.py export` de los assets de la especie, `qa`, `regress` (cada diferencia debe ser la esperada), `baseline`.
6. Actualizar la tabla de especies y las hojas de contacto.

## Convenciones técnicas
- Cabeza 100 % al hueso `Head`; todo lo de la cara se construye dentro de `Heads.build` (se escala con `head.scale`).
- Ojos emisivos solo en ratas (cuesta 1 draw call).
- Rasgos grandes: deben leerse a 10 m.

## Restricciones
- No cambiar cuello, cuerpo ni proporciones compartidas.
- No convertir una especie en caricatura tierna genérica: carácter primero.
- Un parámetro nuevo no debe cambiar a los personajes existentes.

## Validaciones (revisión visual)
- Las tres especies se ven del mismo juego, lado a lado.
- La expresión de cada variante corresponde a su actitud.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` · `python3 tools/asset_pipeline/assetctl.py validate <id>` · `python3 tools/asset_pipeline/assetctl.py regress` para todos los personajes de la especie.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Sin regresiones no intencionales en otras especies.
- QA sin errores en todas las variantes.
- Tabla de especies al día.

## Ejemplos de uso
- «Mejora las expresiones de las ratas»: parámetros nuevos de boca/ceja en `_rat`, valores por variante en `RATS`.
- «Agrega perros callejeros»: tabla `DOG`, `_dog`, orejas caídas, misma receta.
