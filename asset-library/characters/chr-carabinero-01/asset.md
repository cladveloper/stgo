# Carabineros de Chile (`chr-carabinero-01`)

Familia de 12 carabineros que patrullan, dirigen el tránsito o hacen guardia en Santiago Centro. Es variada a propósito: gordos, altos, flacos y chicos, hombres y mujeres, jóvenes y veteranos. Se arman parejas bien santiaguinas, como un grandote con uno chico.

Las fichas están en `CARABINEROS` de `scripts/kit/character_catalog.gd`. El generador elige la variante con `{"variant": N}` (0–11), y `VARIANT_COUNT` vale 12. La Guardia de Palacio de La Moneda es un asset aparte: `chr-carabinero-guard-01`.

## Variantes

| # | Quién | Estatura | Uniforme / objeto |
|---|---|---|---|
| 0 | Sargento gordo y bonachón, veterano con bigote entrecano | 1,69 m | Camisa de manga corta, libreta |
| 1 | Cabo alto y fornido, con lentes de sol y ceño serio | 1,94 m | Guerrera, cinturón táctico |
| 2 | Flaco larguirucho, joven y atento | 1,87 m | Camisa con corbata, radio |
| 3 | Suboficial chico y macizo, de bigote tupido y mirada dura | 1,51 m | Chaleco de tránsito |
| 4 | Recién egresado, chico y flaco, de sonrisa tímida | 1,53 m | Guerrera |
| 5 | Carabinera alta y atlética, con lentes de sol | 1,78 m | Chaleco táctico verde petróleo |
| 6 | Carabinera bajita y firme | 1,49 m | Chaleco de tránsito |
| 7 | Suboficial corpulenta, de lentes finos y sonrisa amable | 1,62 m | Chaqueta institucional cerrada con corbata |
| 8 | Teniente mayor, con canas y bigote fino | 1,73 m | Gorra de plato, guerrera |
| 9 | Grandote de patrulla, el más grande del grupo | 1,98 m | Chaleco táctico negro, luma |
| 10 | Carabinera joven de tránsito | 1,60 m | Chaleco de tránsito, guantes blancos, libreta |
| 11 | Flaco de mediana edad, con lentes y bigote corto | 1,71 m | Camisa arremangada, radio |

Cada variante tiene su nombre en `manifest.json` (`variants`) y su render en `renders/vNN-<nombre>.png`. La hoja con todas es `renders/variants.png`, que también es el preview. Los objetos de mano están en `prop-hand-objects-01`.

## Decisiones

- **Paleta:**
  - verde institucional `#2e4228` (chaqueta y quepí) y `#384d30` (pantalón);
  - camisa verde oliva `#6d805c`;
  - chaleco de tránsito lima `#d7e830` con franjas plata `#e6eae8`;
  - chaleco táctico `#1e2920` o `#1b1d20`;
  - cinturón táctico negro con hebilla plateada y bototos negros.
- **Opciones nuevas del kit**, apagadas por defecto:
  - `top.hoops` (franjas reflectantes) y `top.pouches` (bolsillos tácticos);
  - `top.arm_sleeve` (largo de la manga bajo un chaleco);
  - `gloves`;
  - `props: radio` y `baton`.
- **Pelo bajo la gorra:** con gorra no se dibujan los mechones que nacen bajo la copa; si no, atravesarían el quepí.
- **Mujeres:** se distinguen bajo el quepí por el pelo largo o la melena, aros, rubor y delineado.
- **Triángulos:** 3 066–3 594 por variante, en 2 superficies.

## Uso en el juego

Comportamiento: `scripts/npc/carabinero_npc.gd`, que hereda de `npc_body.gd`. Tiene tres modos:

- `GUARD`: firme en su puesto mirando `look_dir`.
- `PATROL`: recorre `waypoints`; con `partner`, camina al lado del compañero.
- `TRAFFIC`: en una esquina mirando el cruce; dirige el tránsito con la mano.

```gdscript
const Npc := preload("res://scripts/npc/carabinero_npc.gd")
const Model := preload("res://asset-library/characters/chr-carabinero-01/source/generator.gd")
var c: CharacterBody3D = Npc.new()
c.mode = Npc.Mode.PATROL
c.setup(Model.build({"variant": 9}), 1.9, 0.34)
c.waypoints = ruta            # o c.partner = otro_carabinero
parent.add_child(c)
c.global_position = punto
```

Regla del usuario: **solo atacan si son atacados**, y únicamente por el jugador. Contraatacan con un puñetazo (`take_damage`, como los mobs) y vuelven a su puesto o ruta. Nunca inician agresión por cercanía, por correr ni por golpes a otros.

## Avisos de QA conocidos

- **Sentado mide más de 1,45 m** (variantes 1, 2 y 9): son NPC que no conducen y la estatura la pidió el usuario.
- **«En run el cuerpo baja 0,06–0,07 m»:** comparten este aviso todos los personajes del juego.

## Historial

- 0.1.0 (2026-12-21): creado, con 12 variantes. QA: 0 errores.
