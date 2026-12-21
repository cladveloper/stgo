# Armas de las ratas (`prop-rat-weapons-01`)

Armas de los enemigos ratas (`chr-rat-zombie-01`, clave `weapon` de su ficha) y la piedra que lanzan. El daño, el alcance y el ritmo de cada arma están en `scripts/npc/rat_profiles.gd`.

## Variantes

| # | Arma | Quién la usa |
|---|---|---|
| 0 | Bate con clavos (`bat`) | ratas Punk y Choro |
| 1 | Cuchillo (`knife`) | ratas Cuero y Capucha |
| 2 | Fierro (`pipe`) | rata Pálida |
| 3 | Piedras en la mano (`stones`) | ratas Vieja y Chascón |
| 4 | Botella (`bottle`) | sin uso actual |
| 5 | Piedra arrojadiza (`thrown_stone`) | el proyectil de `scripts/npc/thrown_stone.gd` |

El bastón de la rata Tata está en `prop-hand-objects-01`, porque también es un objeto de mano.

## Cómo se construye

- `generator.gd` llama a `Props.standalone(kind)` de `scripts/kit/character_props.gd`, la misma geometría que el juego usa en la mano.
- La piedra arrojadiza usa `Props.stone` con el mismo radio que el proyectil.
- Cada variante tiene su render en `renders/vNN-<nombre>.png`, y la hoja con todas está en `renders/variants.png`.

## Historial

- 0.1.0 (2026-12-21): registrado. La geometría ya existía en el kit.
