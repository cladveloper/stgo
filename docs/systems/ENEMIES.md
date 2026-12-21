# Enemigos: ratas

Las ratas son la familia de enemigos del juego. Cada una pelea distinto según su **arma** y su **tipo**, declarados en su ficha (`scripts/kit/character_catalog.gd`, claves `weapon` y `ai`). El modelo sale del kit de personajes ([../CHARACTER_PIPELINE.md](../CHARACTER_PIPELINE.md)); el comportamiento, de estos archivos:

| Archivo | Rol |
|---|---|
| `scripts/npc/rat_profiles.gd` | Tablas `WEAPONS` y `ARCHETYPES`: todos los números |
| `scripts/npc/rat_zombie.gd` | Máquina de estados: `WANDER`, `CHASE`, `ATTACK`, `DODGE`, `THROW`, `WINDUP`, `CHARGE`, `POUNCE`, `RALLY`, `RECOVER`, `DEAD` |
| `scripts/npc/thrown_stone.gd` | Piedra lanzada (parábola, sin física) |
| `scripts/npc/npc_body.gd` | Base común de NPC: cuerpo, animador, hurtbox, reacción a golpes |
| `scripts/character/prop_carry.gd` | Cómo llevan el arma; sueltan el agarre al golpear |

## Armas (`WEAPONS`)

| Arma | Clip | Daño | Empuje | Alcance (m) | Impacto (s) | Pausa entre golpes (s) |
|---|---|---|---|---|---|---|
| garras (sin arma) | `claw_swipe` | 12 | 4,5 | 1,3 | 0,36 | 1,5 |
| `knife` cuchillo | `stab` | 16 | 2,5 | 1,35 | 0,20 | 1,0 |
| `bat` bate con clavos | `swing` | 24 | 8 | 1,7 | 0,43 | 2,0 |
| `pipe` fierro | `swing` | 20 | 6,5 | 1,6 | 0,43 | 1,8 |
| `cane` bastón | `swing` | 10 | 3,5 | 1,6 | 0,43 | 2,2 |
| `bottle` botella | `swing` | 15 | 4 | 1,4 | 0,43 | 1,6 |
| `stones` piedras | `claw_swipe` de cerca; `throw` de lejos | 10 de cerca; **9 por pedrada** | 3,5 | 1,2; lanza entre 4 y 13 m | 0,33 (suelta) | 2,6 entre pedradas |

## Tipos (`ARCHETYPES`)

Base: 45 de vida, 1,7 m/s persiguiendo.

| Tipo | Vida | Velocidad | Esquiva | Especial |
|---|---|---|---|---|
| `balanced` callejera | ×1 | ×1 | 20 % | — |
| `runner` veloz | ×0,7 | ×1,9 (3,2 m/s) | 40 % | Golpea más seguido (pausa ×0,7) y más suave (daño ×0,75) |
| `brute` bruta | ×2,2 | ×0,85 | 0 % | **Embestida**: toma impulso 0,6 s y carga en línea recta a 7,5 m/s (daño ×1,3, empuje 11). **Aguante**: los golpes no la aturden ni la interrumpen |
| `thrower` lanzadora | ×0,8 | ×1 | 15 % | **Mantiene distancia**: se aleja si el jugador se acerca a menos de 5 m y lanza piedras |
| `leaper` saltadora | ×0,9 | ×1,15 | 25 % | **Salto de ataque** desde 3,2–7 m (daño ×1,1) |
| `elder` vieja | ×1,2 | ×0,75 | 0 % | **Grito**: enfurece 7 s a las ratas a menos de 18 m (velocidad ×1,35, pausa entre golpes ×0,65) |

- **Esquiva**: cuando el jugador *empieza* un golpe a menos de 2,6 m, la rata puede saltar de lado (0,32 s intocable, 1,4 s antes de poder esquivar otra vez).
- **Pedrada**: apunta a donde estaba el jugador al soltarla; moverse de lado o rodar la esquiva.

## Las diez ratas

| # | Nombre | Arma | Tipo | En la plaza |
|---|---|---|---|---|
| 0 | La Cuero | cuchillo | callejera | sí |
| 1 | La Chica | garras | veloz | — |
| 2 | La Pálida | fierro | saltadora | — |
| 3 | La Punk | bate | callejera | sí |
| 4 | La Vieja | piedras | lanzadora | sí |
| 5 | El Capucha | cuchillo | callejera | — |
| 6 | El Chascón | piedras | veloz | sí |
| 7 | El Largo | garras | saltadora | — |
| 8 | El Choro | bate | bruta | sí |
| 9 | El Tata | bastón | vieja | sí |

Guaridas y variantes del mundo: `RAT_HOMES` y `RAT_VARIANTS` en `scripts/main.gd`.

## Recetas

- **Rata nueva**: ficha en `RATS` con `weapon` y `ai`; subir `VARIANT_COUNT` del asset; nada más.
- **Arma nueva**: entrada en `WEAPONS` (con su clip), pose de agarre en `HOLDS` y geometría en `_shape` de `scripts/kit/character_props.gd`.
- **Tipo nuevo**: entrada en `ARCHETYPES`; si trae una habilidad, un valor nuevo de `special` y su estado en `rat_zombie.gd` (`_chase` decide cuándo, `_behave` la ejecuta).
- **Otra familia de enemigos**: extender `npc_body.gd` como hace `rat_zombie.gd`; reutilizar `rat_profiles.gd` como modelo de tablas.

## Pruebas (`capture.gd`, serie R)

| # | Prueba |
|---|---|
| P4–P6 | Persigue y golpea; muere a golpes; reaparece en su guarida |
| R1 | Cada arma hace su daño: bate 24, garras de la veloz 9 |
| R2 | La veloz supera 2,8 m/s |
| R3 | Con probabilidad 1, esquiva golpes |
| R4 | La lanzadora acierta una pedrada desde más de 4 m |
| R5–R6 | El bruto embiste a más de 5,5 m/s y conecta; no se aturde y tiene más de 90 de vida |
| R7 | La saltadora se eleva más de 0,6 m |
| R8 | El grito de la vieja enfurece a una aliada (y no a ella misma) |

## Pendiente

- Las ratas no esquivan ni bloquean pedradas ajenas ni coordinan ataques (cada una decide sola).
- Sin indicador visual de furia.
- Las ranas no huyen de las ratas.
