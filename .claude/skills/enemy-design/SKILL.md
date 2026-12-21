---
name: enemy-design
description: Crear o modificar enemigos (hoy, las ratas): armas con su daño y ritmo, tipos de comportamiento, habilidades especiales y proyectiles. Usar para 'agrega un enemigo', 'un arma nueva', 'que esquiven / lancen / embistan'.
---

# enemy-design

## Objetivo
Que cada enemigo pelee distinto usando datos (arma + tipo) sobre una sola máquina de estados, sin duplicar comportamiento.

## Cuándo utilizarla
- Enemigo nuevo o variante de una familia.
- Arma nueva, o cambiar daño, alcance o ritmo.
- Habilidad nueva (esquivar, lanzar, embestir, saltar, llamar refuerzos).
- No usar para el aspecto del enemigo (→ `character-variation`) ni para golpes del jugador (docs/systems/COMBAT_SYSTEM.md).

## Archivos que puede modificar
- `scripts/npc/rat_profiles.gd` (tablas `WEAPONS`, `ARCHETYPES`)
- `scripts/npc/rat_zombie.gd` (estados y habilidades), `scripts/npc/thrown_stone.gd`
- `scripts/kit/character_catalog.gd` (claves `weapon` y `ai` de la ficha)
- `scripts/kit/character_props.gd` (`HOLDS` y `_shape` del arma)
- `asset-library/animations/anim-humanoid-locomotion-01/source/generator.gd` (clip del golpe)
- `scripts/tools/capture.gd` (prueba de la habilidad), `scripts/main.gd` (`RAT_VARIANTS`, `RAT_HOMES`)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `character-variation`, `character-animation`, `asset-regression-testing`.
- Docs: `docs/systems/ENEMIES.md`, `docs/systems/COMBAT_SYSTEM.md` (contrato de objetivo y de daño).

## Procedimiento
1. Leer `docs/systems/ENEMIES.md`: tablas vigentes y recetas.
2. Variante nueva: ficha en `RATS` con `weapon` y `ai`; subir `VARIANT_COUNT`.
3. Arma nueva: entrada en `WEAPONS` (clip, daño, empuje, alcance, `hit_time` que calce con la pose de impacto del clip, `duration`, `cooldown`); pose en `HOLDS`; forma en `_shape`.
4. Tipo nuevo: entrada en `ARCHETYPES`. Si trae habilidad: valor nuevo de `special`, decisión en `_chase()` (cuándo), ejecución en `_behave()` (estado propio con duración fija) y animación en `_animate()`.
5. Render de la variante con su arma (`tools/qa/studio.sh … --asset=chr-rat-zombie-01 --variants=N`) y del golpe (`--anim=<clip> --t=<hit_time>`).
6. Prueba en `capture.gd` (serie R): generar la rata con `main.spawn_rat(pos, nombre, variante)`, fijar `dodge_chance` si hace falta determinismo, medir el efecto (vida del jugador, velocidad, estado) y limpiar con `queue_free()`.
7. `tools/qa/capture.sh <tag>` completo y `assetctl.py qa chr-rat-zombie-01`.
8. Actualizar `docs/systems/ENEMIES.md` (tablas) y `CHANGELOG.md`.

## Convenciones técnicas
- El daño al jugador va por `target.take_damage({damage, knockback, attacker})`; al enemigo, por `take_hit(hit)`.
- Todo golpe se puede esquivar: se comprueba distancia y frente en el instante del impacto, no al empezar.
- Las habilidades tienen enfriamiento propio (`_special_cd`) y un estado con salida garantizada (tiempo máximo).
- El arma suelta la pose de agarre al golpear (`_carry.weight = 0`).

## Restricciones
- No duplicar la máquina de estados por enemigo: datos en las tablas, un script.
- No hacer habilidades inevitables ni que quiten más de un tercio de la vida de un golpe.
- No cambiar los valores base (45 de vida, 1,7 m/s) sin revisar P4–P6.

## Validaciones (revisión visual)
- El arma se ve sostenida, no pegada; el golpe la mueve con el brazo.
- La habilidad se lee antes de que conecte (toma de impulso, grito, salto).

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`tools/qa/capture.sh <tag>` (serie P y R) · `python3 tools/asset_pipeline/assetctl.py qa chr-rat-zombie-01`.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- La prueba nueva pasa y las anteriores siguen pasando.
- Tablas de `docs/systems/ENEMIES.md` al día.

## Ejemplos de uso
- «Una rata con cadena»: arma `chain` (clip `swing`, alcance 2,0), pose y forma; ficha con `weapon: "chain"`.
- «Que algunas se escondan y embosquen»: `special: "ambush"` con un estado `HIDE` que espera a que el jugador pase cerca.
