# Pipeline de personajes

Cómo crear, variar y modificar personajes. Estilo: [ART_DIRECTION.md](ART_DIRECTION.md). Geometría: [MODELING_GUIDELINES.md](MODELING_GUIDELINES.md). Animación: [ANIMATION_PIPELINE.md](ANIMATION_PIPELINE.md).

## Piezas del sistema

| Archivo | Qué contiene |
|---|---|
| `scripts/kit/character_kit.gd` | `build(ficha)`: piernas, calzado, torso y prenda superior, brazos, capucha |
| `scripts/kit/character_heads.gd` | Cráneos por especie, cara, pelo, lentes, manos, cola |
| `scripts/kit/character_props.gd` | Objetos en la mano (`props`) y cosas puestas (`extras`) |
| `scripts/kit/character_catalog.gd` | **Las fichas**: `BERNARDO`, `ELOISA`, `ROBERTO`, `GABRIEL`, `SEBASTIAN`, `MICHELLE`, `SALVADOR`, `CARABINERO`, `CARABINEROS[12]`, `FROGS[10]`, `RATS[10]` |
| `asset-library/characters/rig-humanoid-01` | Esqueleto compartido (18 huesos) y `skinned_mesh()` |
| `asset-library/characters/chr-*/source/generator.gd` | `CK.build(ficha)`; nada más |

## La ficha

```gdscript
{"name": "RanaGerente", "species": "frog", "scale": 0.82,
 "skin": "#4f9a50", "skin2": "#a9d29a",
 "build": {"girth": 0.98, "shoulders": 1.05},
 "head": {"lid": 0.3, "mouth": "flat", "glasses": "rect"},
 "top": {"type": "suit", "color": "#262d3e", "inner": "#f2f0ea", "tie": "#5a2e22"},
 "bottom": {"type": "pants", "color": "#262d3e"},
 "shoes": {"type": "dress", "color": "#17171a"},
 "props": ["briefcase"]}
```

| Clave | Valores |
|---|---|
| `species` | `human`, `frog`, `rat` |
| `scale` | Estatura final ≈ 2,2 × `scale` (humano). 0,66–0,86 en uso |
| `skin`, `skin2` | Piel o pelaje; `skin2` = vientre/garganta (rana) u hocico (rata) |
| `build` | `girth`, `belly` (m), `shoulders`, `legs`, `arms`, `hips` (multiplicadores; 1 = normal) |
| `head` | Comunes: `scale`, `lid`, `brow`, `mouth`, `glasses` (`rect`, `round`, `cateye`, `thick`, `sun` = lentes de sol rellenos), `glasses_color`, `earrings`, `piercings`, `hair {style, color, streak, low, open, temples}`. Humano: `eyes`, `iris` (escala), `age` (0–1: bolsas, surcos y, desde 0,4, patas de gallo), `liner`, `blush`, `nose` (`true`/`false` o tamaño: 2 = narigón), `beard {style: full\|mustache\|stubble, color}`. Rana: `eyes`, `pupil` (`wide`, `round`), `cute`, `lashes`, `spots`. Rata: `eyes`, `glow`, `ears`, `whiskers`, `cap`, `cigarette`, `tail` |
| `hair.style` | `none`, `messy`, `spiky`, `shaggy`, `bob`, `bun`, `long`, `quiff`, `flow`, `afro`, `slick` (hacia atrás), `side` (corto con partidura). `low` / `open`: hasta dónde bajan los costados y cuánto se abren al frente; `temples`: color de las patillas (canas). Los costados siguen el cráneo fila por fila y se cierran hasta las sienes: **ningún peinado deja la nuca ni los costados pelados** (revisar siempre con `--yaw=160`) |
| `head.hat` | Gorra con visera sobre el pelo: `style` (`kepi` = quepí que se angosta arriba; `peaked` = gorra de plato), `color`, `band`, `visor`, `badge` (insignia; `""` = sin), `strap` (barboquejo; `""` = sin) |
| `top.type` | `tee`, `shirt`, `hoodie`, `sweater`, `jacket`, `suit`, `cardigan`, `coat`, `vest`, `crop`, `track` (chaqueta deportiva cerrada: cierre, cuello alto, franjas en las mangas), `tube` (strapless), `tunic` (guerrera de uniforme: cerrada, cuello alto, botonadura y bolsillos con tapa) |
| `top` (opciones) | `stand` (cuello alto), `stripes` / `stripe_color` (franjas por el costado de la manga larga), `strapless` (altura desde la que torso y hombros son piel), `closed` (terno abotonado: la V llega al primer botón y la corbata se mete bajo la chaqueta), `buttons` (color de la botonadura al centro de una prenda cerrada), `flaps` (bolsillos de pecho con tapa), `hoops` (color de dos franjas reflectantes alrededor del torso: chaleco de tránsito), `pouches` (color de los bolsillos de un chaleco táctico), `arm_sleeve` (largo de la manga de la camisa bajo un chaleco con `arm_color`), `color`, `trim`, `inner`, `sleeve` (`long`, `short`, `rolled`, `none`), `hood` (`none`, `down`, `up`), `pocket`, `cords`, `tucked`, `hem`, `open`, `lapels`, `zipper`, `tie`, `collar`, `band`, `cuff`, `tails`, `midriff`, `roll`, `pattern` (`argyle`, `dots`), `arm_color` |
| `bottom` | `type` (`pants`, `shorts`, `skirt`, `mini`), `color`, `fit` (`slim`, `regular`, `wide`), `rips`, `cuffs`, `tights`, `belt`, `length` (shorts: altura de la basta; 0,4 = bermuda bajo la rodilla; la pierna del short es un tubo propio y `fit` solo lo ensancha a él), `flare` (vuelo de `skirt`/`mini`; 1 = ajustada) |
| `gloves` | Color de los guantes (mano entera); vacío = manos desnudas |
| `shoes` | `type` (`sneaker`, `dress`, `boot`, `combat`, `riding` = bota de montar hasta bajo la rodilla, `heel`, `flat`), `color`, `sole`, `accent`, `toe` (puntera de otro color), `socks` / `sock_height` (calcetines a la vista con pierna descubierta) |
| `props` | `briefcase`, `handbag`, `lunchbox`, `coffee`, `folder`, `notebook`, `clipboard`, `papers`, `pipe`, `cane`, `rifle` (carabina con bayoneta en descanso, culata en el suelo), `radio` (radio portátil; se la acerca a la boca), `baton` (luma colgando de la mano); `{"type", "hand": "L"}` para la izquierda |
| `extras` | `backpack`, `messenger`, `lanyard`, `chain`, `choker`, `watch`, `studs`, `sash` (banda terciada; `colors` = franjas), `pearls`, `tattoo` (brazalete del antebrazo derecho), `wallet_chain` (cadena de billetera, cadera izquierda), `ring_belt` (cinturón con argolla y correa colgante con hueso dinámico `Dyn_strap`; `y` = altura), `belt` (cinturón por fuera de la prenda con hebilla; `y`, `buckle`); `{"type", "color"}` |

Los valores por defecto de cada prenda están en `TOPS` (character_kit.gd) y los de cada cabeza en `HEAD_DEFAULTS` (character_heads.gd).

## Recetas

### Crear un personaje nuevo
1. `assetctl.py search <texto>`: ¿ya existe o es una variante de una familia?
2. Agregar la ficha a `character_catalog.gd` con un comentario de **quién es** (actitud).
3. `assetctl.py new characters chr-<nombre>-01 --name "…"` y dejar el generador como los existentes (`CK.build(CC.FICHA)`).
4. Render: `tools/qa/studio.sh /tmp/x.png --asset=chr-<nombre>-01` (frente), `--yaw=200` (espalda), `--view=head` (cara), `--anim=walk --t=0.2` (movimiento). **Mirar** cada imagen.
5. `assetctl.py export <id>` → `qa <id>` → `validate <id>` → `baseline <id>`.
6. Documentar (`asset.md`, `CHANGELOG.md`, `assetctl.py catalog`).

### Agregar variantes a una familia (ranas, ratas)
1. Agregar fichas al arreglo `FROGS`, `RATS` o `CARABINEROS`. Subir `VARIANT_COUNT` en el generador del asset y agregar la variante al final de `variants` en su `manifest.json`, con `index`, `name`, `title` y `description`. Si no, `validate` da error.
2. Cada variante debe diferir en **al menos tres** de: silueta (`scale`, `build`), color de piel, prenda superior, accesorio, expresión.
3. Render de la familia completa: `--asset=chr-frog-office-01 --variants=0-14`.
4. `export`, `qa`, `baseline`. Si van al mundo, agregarlas a `FROG_VARIANTS` / `RAT_VARIANTS` en `scripts/main.gd`.

### Cambiar ropa, colores o cara de un personaje
Editar su ficha. Nada más. Luego render, `export`, `qa`, `regress` (debe mostrar solo los cambios esperados) y `baseline <id>`.

### Agregar una prenda, peinado, accesorio o rasgo
Va en el **kit**, como opción reutilizable: una entrada en `TOPS` + su geometría en `_torso` (prendas), una rama en `_hair` (peinados), una rama en `character_props.gd` (accesorios). Después correr `assetctl.py qa` y `regress` de **todos** los personajes: un cambio en el kit los afecta a todos.

### Agregar una especie
1. Tabla de cráneo y función `_<especie>` en `character_heads.gd`; entrada en `HEAD_DEFAULTS`; manos en `hand()`.
2. Mantener cuello, cuerpo y sistema de rasgos (`plate`, `stroke`, `fz`).
3. Agregar la especie a la tabla de diferenciación de [ART_DIRECTION.md](ART_DIRECTION.md) y una imagen a `tools/qa/contact_sheets.sh`.

## Rig y skinning

- Esqueleto: `rig-humanoid-01`, 18 huesos con nombres de `SkeletonProfileHumanoid`: `Root`, `Hips`, `Spine`, `Chest`, `Neck`, `Head`, `{Left,Right}{UpperArm,LowerArm,Hand,UpperLeg,LowerLeg,Foot}`. **No se modifica** por personaje.
- Pose de reposo: de pie, brazos colgando. Jerarquía: `Raíz/Scale/Skeleton3D/Body`.
- Pesos: cada pieza va a un hueso, o lleva `ring_bones` (un hueso o `[A, B, peso de B]` por anillo). Brazos y piernas mezclan 25/50/75 % alrededor de codo y rodilla; el torso mezcla Hips/Spine/Chest.
- Cabeza, pelo, cara y lentes: 100 % `Head`. Manos: `Hand`. Accesorios: el hueso que los lleva.
- Contrato de altura: sentado (`drive_sit`) ≤ 1,45 m (lo mide `asset_qa.gd`).

## Integración en el juego

- Jugables: lista `PLAYABLES` y `PLAYABLE_NAMES` en `scripts/player.gd` (Tab rota; `-- --character=N` elige el inicial).
- NPC y mobs: `scripts/npc/` (`npc_body.gd`, `office_worker.gd`, `rat_zombie.gd`, `carabinero_npc.gd`); se instancian en `scripts/world/npc_spawner.gd`.
  - Ranas (`office_worker.gd`): saludan al jugador. Si las golpean, huyen corriendo por su ruta de vereda (destino con línea despejada) y las vecinas a ≤ 6 m también se asustan; después retoman la rutina.
  - Carabineros (`carabinero_npc.gd`): solo atacan si el jugador los golpea (`hit_received` con `attacker` = jugador). Contraatacan con `take_damage`, igual que los mobs, y vuelven a su puesto.
- El `CharacterAnimator` busca el `Skeleton3D` y anima su padre (`Scale`).

## Vida: pelo, objetos, pestañeo y armas

| Qué | Cómo se pide en la ficha | Dónde vive |
|---|---|---|
| Pelo que se mueve | `hair.style`: `quiff` (jopo con rebote), `flow` (melena larga en dos tramos + mechones), `afro` | `_quiff`, `_flow` en `character_heads.gd`; simulación en `scripts/character/bone_dynamics.gd` |
| Hueso dinámico propio (correa, cola, mechón) | En la pieza: `var b := KC.dyn(c, "nombre", "HuesoPadre", origen, punta, {"stiffness", "damping", "gravity", "limit"})` y usar `b` como hueso o en `ring_bones` | `kit_common.gd`; choca con las esferas de `c.colliders` (pecho, columna, hombros, cuello) |
| Objeto en la mano | `props: ["coffee"]` o `{"type": "folder", "hand": "L"}` | Pose de agarre y de uso en `HOLDS`, forma en `_shape` (`character_props.gd`); se aplican con `prop_carry.gd` |
| Arma (ratas) | `weapon: "bat"` (`knife`, `pipe`, `stones`, `cane`, `bottle`) | Igual que los objetos; daño y ritmo en `scripts/npc/rat_profiles.gd` |
| Pestañeo | Automático en todas las especies | `_lids` en `character_heads.gd` (malla `Lids`, oculta) + `face_blink.gd` |
| Chaqueta motoquera | `top.biker: true` (charreteras, cinturón con hebilla, cierre de bolsillo, imperdible) | `_torso` |
| Medias rotas | `bottom.rips: true` con `tights` | `_legs` |

Reglas:
- Un objeto de mano se dibuja **como debe verse con el brazo en su pose de agarre**, en ejes del mundo y relativo al punto de agarre `g`; `_prop` lo lleva al reposo. Nunca colgarlo de un brazo recto.
- Los huesos `Dyn_*` no llevan animación y no cuentan para la altura (el control de calidad los excluye); cada uno cuesta una simulación por cuadro: usar pocos (hoy, 1 a 4 por personaje).
- La malla `Lids` no se exporta al GLB.
