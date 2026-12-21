# Estudio técnico de KayKit (packs CC0) — qué aprender para Santiago Open World

Fecha del estudio: 2026-12-21. Autor: agente de investigación (technical artist).
Objetivo: extraer **decisiones técnicas** (no la estética medieval) de los packs gratuitos de KayKit para diseñar nuestro sistema modular de personajes, vehículos, props y animaciones.

**Cómo leer este documento.** Todo número viene de medir los archivos glTF/GLB/PNG originales con scripts propios (parser glTF en Python + numpy), salvo donde dice *(leído)* (README, LICENSE, página de itch) o *(inferencia)*. Lo que no se pudo comprobar está en la sección 10.

## 0. Fuentes y método

| Fuente | Qué se analizó |
|---|---|
| `KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0` (GitHub, `main`) | 5 GLB de personajes, 27 glTF de accesorios, 4 texturas, README, LICENSE |
| `KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0` | 4 GLB de personajes, 13 glTF de accesorios, 1 textura, README, LICENSE |
| `KayKit-Game-Assets/KayKit-Prototype-Bits-1.0` | 72 glTF, 1 textura, README, LICENSE |
| `kaylousberg.itch.io/kaykit-character-animations` | Solo la descripción pública *(leído)*; no se descargó nada |

- 121 archivos glTF/GLB analizados como datos. No se ejecutó ningún script de los repos. No se analizaron FBX ni OBJ.
- Descargas y scripts (fuera del repo, carpeta temporal de sesión): `…/scratchpad/kaykit_study/dl/` y `…/scratchpad/kaykit_study/scripts/` (`gl.py` parser, `chars.py` geometría, `rig.py` rig/skin, `weights.py` pesos por zona, `uv.py` paleta, `anim.py` y `motion.py` animación, `static.py` props).
- Unidades: las de los archivos ("u"). KayKit no declara metros; un personaje mide ≈2,19 u. Para comparar con nuestro humano de 1,8 m se dan también fracciones de la altura.
- Normales "duras/suaves": una arista compartida por dos triángulos es **dura** si las normales de vértice difieren más de 1° entre ambos lados; **suave** si coinciden.

## 1. Licencia, organización y nombres

**Licencia** *(leído en los tres `LICENSE.txt` y READMEs)*: CC0 1.0. Uso personal, educativo y comercial, sin atribución obligatoria (se agradece el crédito a Kay Lousberg). La página de animaciones agrega el pedido de no revender copias sin modificar. Cada pack tiene versión gratuita, EXTRA y SOURCE (de pago); solo se estudió la gratuita.

**Estructura de carpetas** (igual patrón en los tres repos, empaquetado como addon de Godot):

```
addons/kaykit_<pack>/
  Characters/{gltf,fbx}/   <Personaje>.glb + <pack>_texture.png   (solo packs de personajes)
  Assets/{gltf,fbx,obj}/   <accesorio>.gltf + .bin + textura      (un archivo por pieza)
  Textures/ | Assets/textures/   copia de la textura
  Samples/, contents.png, LICENSE.txt
```

- La textura se **duplica** en cada carpeta de formato; los glTF sueltos la referencian por URI relativa, los GLB la llevan embebida (mismos bytes).
- Exportador *(leído en `asset.generator`)*: Blender glTF I/O v1.7.33 (los 9 GLB de personajes) y v3.4.50 (los 112 glTF sueltos).

**Convenciones de nombres medidas**

| Elemento | Convención | Ejemplos |
|---|---|---|
| Archivo de personaje | `PascalCase` con `_` para variante | `Knight.glb`, `Rogue_Hooded.glb`, `Skeleton_Minion.glb` |
| Archivo de accesorio (Adventurers) | `snake_case`, sufijo de variante | `sword_1handed.gltf`, `shield_round_color.gltf`, `mug_full.gltf` |
| Archivo de accesorio (Skeletons) | `Prefijo_Pack_Nombre_Variante` | `Skeleton_Shield_Large_A.gltf`, `Skeleton_Arrow_Broken_Half.gltf` |
| Prototype Bits | `Familia_Variante_Letra` (mezcla mayúsculas/minúsculas) | `Primitive_Slope_Half_InnerCorner`, `Wall_Window_Open`, `target_pieces_A`, `table_medium_long` |
| Nodo de malla con skin | `<Personaje>_<Parte>` | `Knight_Head`, `Knight_Body`, `Knight_ArmLeft`, `Knight_LegRight` |
| Nodo de accesorio | `<Manos>_<Arma>` o `<Personaje>_<Pieza>` | `1H_Sword`, `2H_Staff`, `1H_Sword_Offhand`, `Knight_Helmet`, `Mage_Cape` |
| Material | uno, con el nombre de la textura | `knight_texture`, `skeleton`, `prototype_texture` |
| Huesos | minúsculas, lado con sufijo `.l` / `.r` | `upperarm.l`, `handslot.r`, `control-toe-roll.l`, `IK-foot.r` |
| Animaciones | `Categoría_Acción_Variante` en `PascalCase` con `_` | `Walking_A`, `1H_Melee_Attack_Chop`, `Sit_Chair_Down` |

Inconsistencias reales (no imitar): los datos de malla de Adventurers conservan nombres por defecto de Blender (`Cube.125`, `PrototypePete_body.020`; este último sugiere una malla base común, *inferencia*); en Skeletons ya coinciden con el nodo. El pack se llama "Adventures" en el repo y "Adventurers" en el README. El README dice 75 animaciones; el GLB trae 76 (incluye `T-Pose`).

## 2. Personajes: geometría

### 2.1 Presupuesto por personaje (triángulos / vértices)

| Personaje | Skin tris | Skin vért. | Accesorios rígidos tris | Total tris | Mallas (skin + rígidas) |
|---|---|---|---|---|---|
| Barbarian | 4.045 | 3.342 | 2.498 | 6.543 | 6 + 7 |
| Knight | 4.148 | 3.716 | 2.804 | 6.952 | 6 + 9 |
| Mage | 4.029 | 3.348 | 1.654 | 5.683 | 6 + 6 |
| Rogue | 4.263 | 3.511 | 2.114 | 6.377 | 6 + 6 |
| Rogue_Hooded | 3.921 | 3.196 | 2.114 | 6.035 | 6 + 6 |
| Skeleton_Mage | 4.280 | 3.716 | 308 | 4.588 | 8 + 1 |
| Skeleton_Minion | 5.288 | 4.858 | 0 | 5.288 | 9 + 0 |
| Skeleton_Rogue | 4.704 | 4.811 | 574 | 5.278 | 8 + 2 |
| Skeleton_Warrior | 5.104 | 5.048 | 830 | 5.934 | 9 + 1 |

En Adventurers **todas** las armas y escudos del personaje vienen dentro del GLB, visibles a la vez (el motor debe ocultar las que no usa). En Skeletons el GLB solo trae sombrero/capa; las armas van aparte.

### 2.2 Presupuesto por pieza

| Pieza | Tris (rango en los 5 Adventurers) | Knight: tris / vértices / posiciones únicas |
|---|---|---|
| Cabeza (`_Head`) | 773 – 1.115 | 956 / 727 / 527 |
| Torso (`_Body`) | 1.004 – 1.230 | 1.052 / 1.141 / 540 |
| Brazo (c/u) | 468 – 594 | 594 / 486 / 299 |
| Pierna (c/u) | 408 – 476 | 476 / 438 / 240 |
| Sombrero/casco (rígido, hueso `head`) | 396 – 654 (Skeletons 308 – 830) | 480 |
| Capa (rígida, hueso `chest`) | 78 – 84 (53–56 vértices, un plano) | 84 |
| Arma 1 mano | 150 (varita) – 584 (ballesta) | espada 300 |
| Arma 2 manos | 412 – 792 | espada 412 |
| Escudo | 262 – 420 | redondo 284 |

- La cabeza del Knight son **8 cáscaras separadas** (cráneo 518 tris + 2 cejas/ojos de 76 + 2 de 66 + 2 orejas de 56 + nariz 42): los rasgos son geometría intersectada, no textura ni topología continua. En Skeletons, ojos y mandíbula son mallas aparte (`_Eyes`, `_Jaw`, `_Skull`/`_Head`).
- Brazos y piernas son **volúmenes cerrados** (0 aristas de borde) que se clavan dentro del torso; no están soldados a él.

### 2.3 Proporciones (pose de reposo; Rogue/Knight; altura H ≈ 2,19 u)

| Medida | Unidades | Fracción de H |
|---|---|---|
| Altura total sin sombrero | 2,19 (Barbarian 2,186; Rogue 2,187; Mage 2,203; Knight 2,315 con pelo; Skeletons 2,166; Dummy 2,197) | 1,00 |
| Altura con sombrero | 2,40 (Barbarian) – 2,72 (Mage) | 1,10 – 1,24 |
| Cabeza: alto (malla) | ≈1,02 (1,17 → 2,19) | 0,47 |
| Cabeza: ancho × fondo | 0,98 (1,09 con orejas) × ≈1,0 | 0,45 |
| "Cabezas de alto" | 2,15 | — |
| Torso: alto | 0,87 (0,376 → 1,25) | 0,40 |
| Torso: ancho en hombros / en caderas | 0,56 / 0,87 (forma de pera) | 0,26 / 0,40 |
| Distancia entre articulaciones de hombro | 0,424 (±0,212) a y = 1,107 | 0,19 (altura 0,51) |
| Brazo: articulación → punta de mano | 0,76 (0,242 + 0,260 + 0,074 + mano) | 0,35 |
| Envergadura en T | 1,94 | 0,89 |
| Grosor de brazo / pierna | 0,21 – 0,28 / 0,21 | ≈0,10 |
| Pierna: alto de la malla | 0,53 | 0,24 |
| Cadena de pierna: muslo / canilla / tobillo-al-suelo | 0,227 / 0,149 / 0,145 | 0,10 / 0,07 / 0,07 |
| Separación entre articulaciones de cadera | 0,342 (±0,171) | 0,16 |
| Pie: largo × ancho | 0,40 × 0,24 | 0,18 × 0,11 |

Lectura: silueta "chibi" de ~2 cabezas, torso más ancho abajo que arriba, piernas muy cortas (24 % de H) y manos/pies sobredimensionados. El hueso `head` nace en y = 1,241 (0,57 H); no hay cuello.

### 2.4 Nivel de detalle y normales

- **Secciones**: los anillos de brazos y piernas tienen **14 posiciones únicas** (sección de cuadrado redondeado, no un cilindro regular), con ≈24 niveles de anillo a lo largo del brazo. Barril de Prototype Bits: 384 tris.
- **Normales mixtas (ni todo plano ni todo suave)**. Knight, mallas con skin: 3.716 vértices para 2.145 posiciones únicas (×1,73; el exceso son aristas duras y costuras UV). De 6.171 aristas internas, **18 % son duras**. Las suaves tienen un ángulo diedro mediano de 6–12° (máx. 45–61°); las duras, mediano de 56–64°.
- Los rangos se solapan (hay suaves de hasta 61° y duras desde 2°), así que **no es un auto-smooth por ángulo único**; lo más probable es que las aristas duras estén marcadas a mano en bordes de pieza y biseles *(inferencia)*.
- Solo triángulos (`mode 4`), atributos `POSITION`, `NORMAL`, `TEXCOORD_0` (+ `JOINTS_0`/`WEIGHTS_0`). Sin colores de vértice, sin tangentes, sin segundo UV.

### 2.5 Escala, orientación y pivote

- Y arriba; el personaje **mira a +Z** (pies hasta z = +0,26; capa en z < 0). Origen en el suelo entre los pies (y mínimo = 0,000).
- Nodo raíz `Rig` con transformación identidad; ningún nodo tiene escala distinta de 1 en los 121 archivos (transformaciones aplicadas antes de exportar).
- Accesorios sueltos: origen en el **punto de agarre** (espada: y de −0,37 a +1,41, origen en la empuñadura), alineados al eje del objeto.

## 3. Rig y skinning

### 3.1 Jerarquía (41 huesos, idéntica en los 9 personajes)

Posición de reposo de cada articulación igual con diferencia < 0,001 u entre los 9 GLB. Reposo de nodos = matrices de bind (error 1e-5).

```
Rig (nodo, identidad)
├─ <Personaje>_Head / _Body / _ArmLeft / _ArmRight / _LegLeft / _LegRight   (mallas con skin)
└─ root                         (0, 0, 0)                 sin pesos
   ├─ hips                      (0, 0.406, 0)             DEFORMA
   │  ├─ spine                  (0, 0.598, 0)             DEFORMA
   │  │  └─ chest               (0, 0.973, 0)             DEFORMA   ← ranura de capa
   │  │     ├─ upperarm.l/.r    (±0.212, 1.107, 0)        DEFORMA
   │  │     │  └─ lowerarm      (±0.454, 1.107, −0.014)   DEFORMA
   │  │     │     └─ wrist      (±0.713, 1.107, 0)        DEFORMA
   │  │     │        └─ hand    (±0.787, 1.107, 0)        DEFORMA
   │  │     │           └─ handslot.l/.r (±0.883, 1.049, 0)  ranura, sin pesos
   │  │     └─ head             (0, 1.241, 0)             DEFORMA   ← ranura de sombrero
   │  └─ upperleg.l/.r          (±0.171, 0.519, 0)        DEFORMA
   │     └─ lowerleg            (±0.171, 0.292, 0.008)    DEFORMA
   │        └─ foot             (±0.171, 0.145, −0.019)   DEFORMA
   │           └─ toes          (±0.171, 0.026, 0.096)    DEFORMA
   ├─ kneeIK.l/.r               (±0.171, 0.292, 0.576)    control
   ├─ control-toe-roll.l/.r → control-heel-roll → { control-foot-roll → { heelIK, IK-foot }, IK-toe }   control
   ├─ elbowIK.l/.r              (±0.454, 1.107, −0.589)   control
   └─ handIK.l/.r               (±0.713, 1.107, 0)        control
```

- **20 huesos deforman** (hips, spine, chest, head y, por lado, upperarm, lowerarm, wrist, hand, upperleg, lowerleg, foot, toes). **21 no tienen pesos**: `root`, 2 ranuras y 18 de control/IK. Excepción medida: `Skeleton_Minion_Body` asigna 466 vértices a `root`.
- Los 18 huesos de control son hijos directos de `root`, se exportan dentro del skin y **se animan en cada clip**, pero no deforman nada: son peso muerto en el motor.
- **Pose de reposo: T** con brazos horizontales sobre ±X. Codo y rodilla tienen una pre-flexión mínima (codo 0,014 u hacia atrás, rodilla 0,008 u hacia adelante), típica de rigs con IK. El eje local Y de cada hueso apunta a lo largo del hueso (convención Blender).
- Sin cuello, sin clavículas, sin dedos, sin huesos faciales.

### 3.2 Influencias por vértice

| Personaje | 1 hueso | 2 | 3 | 4 | Máx. |
|---|---|---|---|---|---|
| Knight | 26,5 % | 36,7 % | 30,3 % | 6,5 % | 4 |
| Barbarian | 28,3 % | 29,6 % | 39,1 % | 3,1 % | 4 |
| Mage | 26,9 % | 27,9 % | 42,1 % | 3,2 % | 4 |
| Rogue | 31,9 % | 31,8 % | 33,5 % | 2,8 % | 4 |
| Skeletons (4) | 35 – 46 % | 27 – 32 % | 23 – 37 % | 0 % | 3 |

Los pesos suman 1 en todos los vértices. Los vértices con 4 influencias están solo en las piernas (zona tobillo/pie).

### 3.3 Cada pieza solo conoce sus propios huesos

| Malla | Huesos que la deforman | Nota |
|---|---|---|
| `_Head` | `head` (100 %, rígida) | cualquier cabeza se cambia sin tocar pesos |
| `_Body` | `hips`, `spine`, `chest` | nunca pesa a brazos, piernas ni cabeza |
| `_ArmLeft/Right` | `upperarm`, `lowerarm`, `wrist`, `hand` | **cero peso de `chest`** |
| `_LegLeft/Right` | `upperleg`, `lowerleg`, `foot`, `toes` | **cero peso de `hips`** |

Hombro y cadera **no se deforman**: el brazo es una cápsula cerrada 100 % `upperarm` en su arranque, metida dentro del torso. Así se evita el problema clásico de la axila y las piezas se vuelven intercambiables.

### 3.4 Perfiles de peso medidos (Rogue; peso medio por anillo)

| Zona | Anillo → pesos |
|---|---|
| Codo (articulación en x = 0,454) | x 0,33 → 92/8 (upper/lower) · 0,38 → 76/24 · 0,46 → 20/80 · 0,54 → 5/95 |
| Muñeca–mano (0,713 / 0,787) | x 0,68 → lower 60, wrist 30, hand 10 · 0,77 → 27/36/37 · 0,84 → 7/9/84 |
| Rodilla (y = 0,292) | y 0,37 → 90/10 (upper/lower) · 0,29 → 73/27 · 0,28 → 66/31 · 0,22 → 22/65 (+foot 12) |
| Pie | todo el pie mezcla `foot` ≈ 0,40–0,50 con `toes` ≈ 0,40–0,45 (los dedos no se doblan aparte) |
| Torso | y 0,4 → hips 68 / spine 32 · 0,6 → 49/48 · 1,0 → spine 52 / chest 41 · 1,2 → chest 90 |

El codo se resuelve con **dos anillos que flanquean la articulación** (no hay un anillo exactamente en el eje) y una mezcla que se extiende ≈ ±0,1 u. Con extremidades tan cortas y gruesas no hace falta más.

### 3.5 Ranuras de accesorios

| Ranura | Padre | Qué cuelga | Transformación local típica del accesorio |
|---|---|---|---|
| `handslot.r` | `hand.r` (offset 0, 0.096, −0.058; girada 90° en Z) | arma principal, jarra, arrojadizo | t ≈ (0, 0.033, 0), giro 180° en Y |
| `handslot.l` | `hand.l` | escudo, libro, arma secundaria (`_Offhand`) | escudos t = (0, 0.017, 0.156) |
| `head` | `chest` | casco, sombrero, capucha | t = (0, −0.026, 0); sombrero de mago (0, 0.543, 0) |
| `chest` | `spine` | capa (plano de 84 tris, rígido, material a dos caras) | t = (0, 0.243, 0) |

Las ranuras de mano son huesos propios (no se cuelga del hueso `hand` directamente), lo que permite ajustar el agarre una vez para todo el catálogo. No hay ranuras de espalda ni de cadera.

## 4. Animaciones (medidas en los GLB)

### 4.1 Formato de los clips

| Propiedad | Valor medido |
|---|---|
| Clips por GLB | Adventurers **76**; Skeletons **95** (los 76 + 19 propios) |
| Muestreo | horneado a **30 fps** (claves cada 33,3 ms), interpolación `LINEAR` |
| Pistas por clip | 41 de rotación + 41 de traslación (los 41 huesos, cada cuadro) + 1–41 de escala |
| Escala | **nunca se anima** (todas las pistas de escala son constantes) |
| Duración | mín. 0 s (7 poses de 1 cuadro), mediana **1,067 s (32 cuadros)**, máx. 4,0 s |
| Duraciones más repetidas | 1,067 s ×18 · 1,6 s ×8 · 0,8 s ×6 · 0,667 s ×4 · 0,4 s ×4 (múltiplos de 4 cuadros) |
| Loop (primera pose = última, < 1°) | 50 de los 69 clips con más de 1 cuadro |
| Peso en disco (Knight, 3,66 MB) | mallas 0,34 MB · textura 14 KB · binario de animación 1,33 MB · JSON ≈ 2,2 MB (8.839 accessors, casi todos de animación) |

**Más del 95 % de cada GLB es animación, y está duplicada**: los datos de los 76 clips son numéricamente idénticos en los 5 Adventurers, y los 95 en los 4 Skeletons. Entre packs, 61 de los 76 clips compartidos coinciden (< 1°) y 15 fueron retocados (caminar, correr, `Lie_*`, `Death_B`, `2H_Melee_Attack_Chop`).

**In-place**: el hueso `root` no se traslada salvo en `Dodge_*` (0,25–0,65 u; no vuelven al origen) y un rebote de 0,05 u en Y en `Running_A`. `root` rota en giros y apuntados (`2H_Melee_Attack_Spin` 180°, `*_Ranged_Aiming` 15–25°). Los avances de los ataques se hacen moviendo `hips` hasta 0,36 u y volviendo al origen. En Skeletons hay clips con desplazamiento real de `root` (`Spawn_Air` 2 u en Y, `Death_C_Skeletons` 0,71 u).

### 4.2 Lista completa (Adventurers, duración en s)

| Categoría | Clips |
|---|---|
| General (16) | `Idle` 1,07 · `Unarmed_Idle` 1,07 · `2H_Melee_Idle` 1,07 · `Interact` 1,30 · `PickUp` 1,30 · `Use_Item` 1,60 · `Throw` 1,37 · `Cheer` 1,67 · `Hit_A` 0,67 · `Hit_B` 0,87 · `Death_A` 0,80 · `Death_B` 2,63 · `Death_A_Pose`, `Death_B_Pose`, `T-Pose`, `Unarmed_Pose` (1 cuadro) |
| Locomoción (17) | `Walking_A` 1,07 · `Walking_B` 1,07 · `Walking_C` 1,60 · `Walking_Backwards` 1,07 · `Running_A` 0,80 · `Running_B` 1,07 · `Running_Strafe_Left/Right` 0,80 · `Jump_Start` 0,60 · `Jump_Idle` 1,07 · `Jump_Land` 0,67 · `Jump_Full_Short` 1,17 · `Jump_Full_Long` 2,33 · `Dodge_Forward/Backward/Left/Right` 0,40 |
| Cuerpo a cuerpo (19) | `1H_Melee_Attack_Chop` 1,07 · `_Slice_Diagonal` 1,00 · `_Slice_Horizontal` 1,07 · `_Stab` 1,60 · `2H_Melee_Attack_Chop` 1,63 · `_Slice` 1,10 · `_Spin` 2,40 · `_Spinning` 0,67 · `_Stab` 1,60 · `Dualwield_Melee_Attack_Chop` 1,27 · `_Slice` 1,17 · `_Stab` 1,60 · `Unarmed_Melee_Attack_Kick` 0,93 · `_Punch_A` 1,47 · `_Punch_B` 1,67 · `Block` 1,07 · `Blocking` 1,07 · `Block_Hit` 1,07 · `Block_Attack` 1,07 |
| Distancia y magia (12) | `1H_Ranged_Aiming` 1,07 · `_Reload` 1,17 · `_Shoot` 1,07 · `_Shooting` 1,60 · `2H_Ranged_Aiming` 1,60 · `_Reload` 1,60 · `_Shoot` 1,07 · `_Shooting` 1,07 · `Spellcast_Long` 2,53 · `Spellcast_Raise` 2,10 · `Spellcast_Shoot` 0,93 · `Spellcasting` 0,67 |
| Simulación (12) | `Sit_Chair_Down` 0,80 · `_Idle` 3,60 · `_StandUp` 0,80 · `_Pose` · `Sit_Floor_Down` 1,00 · `_Idle` 4,00 · `_StandUp` 1,13 · `_Pose` · `Lie_Down` 3,00 · `_Idle` 2,67 · `_StandUp` 2,33 · `_Pose` |

Extras de Skeletons (19): `Idle_B` 2,13 · `Idle_Combat` 4,27 · `Running_C` 0,80 · `Walking_D_Skeletons` 1,60 · `1H_Melee_Attack_Jump_Chop` 1,33 · `Spellcast_Summon` 4,30 · `Taunt` 1,03 · `Taunt_Longer` 3,00 · `Spawn_Air` 1,30 · `Spawn_Ground` 1,30 · `Spawn_Ground_Skeletons` 3,57 · `Death_C_Skeletons` 2,00 · `Death_C_Skeletons_Resurrect` 2,70 · `Skeletons_Awaken_Floor` 2,30 · `_Floor_Long` 3,83 · `_Standing` 1,00 · y 3 poses.

**Gramática de nombres** (deducida de la lista):
- Prefijo de equipamiento `1H_`, `2H_`, `Dualwield_`, `Unarmed_` + tipo `Melee`/`Ranged` + `Attack` + acción.
- Tríos de transición: `X_Start → X_Idle → X_Land` (salto) y `X_Down → X_Idle → X_StandUp` (sentarse, acostarse). `Jump_Start` termina en la pose de `Jump_Idle`; `Jump_Full_Short` es el salto completo en un clip.
- Verbo simple = un disparo (`Shoot`, `Block`); gerundio = loop sostenido (`Shooting`, `Blocking`, `Spellcasting`, `2H_Melee_Attack_Spinning`).
- `_Pose` = un cuadro, para congelar o mezclar. `_A/_B/_C` = variantes intercambiables.

### 4.3 Lenguaje de movimiento (cinemática directa sobre Knight)

**Postura base**: `Idle` no es una T relajada. Caderas más bajas que en reposo (0,368–0,392 contra 0,406), rodillas flexionadas 23–47°, brazos separados **55–59° de la vertical** y codos doblados ≈60°. Los brazos nunca cuelgan pegados al cuerpo (con un torso tan ancho lo atravesarían).

| Clip | Ciclo | Rebote de cadera (Y) | Zancada del pie (Z) / despegue | Muslo (sagital) | Rodilla | Giro línea de caderas | Giro línea de hombros | Inclinación del torso | Balanceo del brazo |
|---|---|---|---|---|---|---|---|---|---|
| `Idle` | 1,07 s | 0,024 u (1,1 % H), una bajada suave | — | 9° | 23–47° | 0 | 0 | 0 | 5° |
| `Walking_A` | 1,07 s (2 pasos) | 0,054 u (2,5 % H) | 0,40 u (18 % H) / 0,18 u | −36…+82° | 0–138° | ±7° | 0° | lateral ±3° | 69° |
| `Walking_B` | 1,07 s | 0,054 | 0,39 / 0,18 | −33…+80° | 0–131° | ±7° | 0° | −3° fija | 30° |
| `Walking_C` | 1,60 s | 0,054 | 0,39 / 0,15 | −28…+61° | 0–127° | ±14° | 0° | 0 | 20° |
| `Running_A` | 0,80 s (2 pasos) | 0,153 u (7 % H, incluye 0,05 de `root`) | 0,60 u (27 % H) / 0,24 u | −9…+62° | 0–145° | ±30° | ±14° | **+19° adelante** | 21° |
| `Running_B` | 1,07 s | 0,079 | 0,60 / 0,20 | −8…+59° | 25–136° | ±30° | ±28° | +11° | 34° |
| `Jump_Idle` | 1,07 s | 0,064 | — | 31–36° | 45–75° | — | — | 0–4° | brazos a 79–86° de la vertical |

- El rebote de cadera va **siempre por debajo** de la altura de reposo: el personaje camina "sentado". En `Running_A` la curva es asimétrica: ≈5 cuadros planos arriba (vuelo), caída al mínimo en 4 cuadros y rebote en 2.
- Caminar casi no rota el torso (hombros 0°); correr sí (caderas ±30°). Las piernas diminutas se compensan con ángulos enormes (muslo a 82°, rodilla a 138–145°).
- Velocidad implícita *(inferencia: 2 × zancada / ciclo)*: caminar ≈ 0,75 u/s, correr ≈ 1,5 u/s.

**Acciones: pose a pose con golpe seco y esperas** (velocidad de `handslot.r`; H/s = alturas por segundo):

| Clip | Dur. | Anticipación | Impacto (pico) | Después |
|---|---|---|---|---|
| `1H_Melee_Attack_Stab` | 1,60 s | pico menor en 0,10 s, espera en 0,2–0,3 s | **12,1 u/s (5,5 H/s) en 0,37 s (23 %)** | velocidad ≈0 de 0,5 a 0,8 s; recuperación lenta (≤0,6 u/s) hasta 1,6 s |
| `1H_Melee_Attack_Slice_Horizontal` | 1,07 s | 0–0,2 s | 10,5 u/s en 0,27 s (25 %); hombros giran 73° | recuperación 0,4–1,07 s |
| `1H_Melee_Attack_Chop` | 1,07 s | 0–0,5 s; la cadera sube a 0,508 en 0,60 s | 5,4 u/s en 0,57 s (53 %); la cadera cae a 0,327 en 0,67 s | 0,7–1,07 s |
| `2H_Melee_Attack_Chop` | 1,63 s | 0–0,6 s (torso −15°) | 0,77–0,87 s (≈50 %); torso +20° | casi inmóvil desde 1,0 s |
| `Unarmed_Melee_Attack_Punch_A` | 1,47 s | 0–0,3 s | 9,0 u/s en 0,47 s (32 %); hombros giran 79° | 0,5–1,47 s |
| `Unarmed_Melee_Attack_Kick` | 0,93 s | 0–0,2 s | pie adelante máx. en 0,37 s; torso 24° atrás | 0,4–0,93 s |
| `Throw` | 1,37 s | 0–0,57 s | 13,0 u/s en 0,67 s (49 %) | 0,8–1,37 s |
| `Hit_A` / `Hit_B` | 0,67 / 0,87 s | ninguna | pico en **0,07 s** (2 cuadros) | el 90 % del clip es asentamiento |
| `Jump_Start` | 0,60 s | agachada hasta 0,274 (0,118 bajo la cadera de idle) en 0,27 s | despegue 0,37 s; tope 0,506 en 0,40 s | — |
| `Jump_Land` | 0,67 s | — | cadera al mínimo 0,245 en 0,20 s | recupera hasta 0,67 s |
| `Dodge_*` | 0,40 s | ninguna | pico en 0,07 s; `root` se desplaza 0,25–0,65 u | — |
| `Interact` / `PickUp` | 1,30 s | — | alcance máx. ≈0,5 s (`PickUp`: cadera baja a 0,29, torso 26°) | vuelve en 0,6–1,3 s |

Patrón común: el gesto útil ocurre en el primer 25–50 % del clip, dura 2–4 cuadros a 4–6 H/s, y el resto es espera y recuperación lenta (cancelable por el juego). Las reacciones (`Hit`, `Dodge`) no tienen anticipación.

## 5. Materiales y texturas

| Pack | Materiales | Parámetros PBR | Textura |
|---|---|---|---|
| Adventurers | 1 por personaje (`knight_texture`, etc.) | metallic 0, roughness 0,5, `doubleSided` true | 1024×1024 RGBA PNG, 14–17 KB; **una por personaje** (Rogue y Rogue_Hooded comparten) |
| Skeletons | `skeleton` + `Glow` (solo ojos) | metallic 0, roughness 0,5; `Glow`: emisivo (1, 1, 0,19), sin textura | **una** `skeleton_texture.png` para los 4 personajes y sus 13 accesorios |
| Prototype Bits | 1 (`prototype_texture`) | metallic 0, roughness 0,4, una cara | **una** para las 72 piezas |

Solo `baseColorTexture`: sin mapas de normales, rugosidad, metal ni emisión. Sampler: magnificación `LINEAR`, minificación `LINEAR_MIPMAP_LINEAR`.

**Estructura de la paleta** (medida en `knight_texture.png`): grilla de **8 × 4 celdas de 128 × 256 px**. Cada celda es un **degradado vertical** claro arriba → oscuro abajo (≈85 tonos por columna, con ≈28 px planos en cada extremo). Los últimos 20 px de ancho (x ≥ 108, y de 20 a 235) son una **franja plana** con el tono medio del degradado. El README *(leído)* indica que puede reducirse a 128×128 (celda de 16×32 px).

**Cómo se mapean los UV**

| Medida | Resultado |
|---|---|
| Celdas usadas por personaje | Knight 15, Rogue 17, Mage 18, Barbarian 19 (de 32); Skeletons 7–11 |
| Celdas por pieza | 1–7 (torso 6–7; brazo 3–5; pierna 2–4; cabeza 3–4; arma 2–4) |
| Tamaño de un triángulo en UV | mediana 5–12 px de ancho y 8–23 px de alto; máximo hasta 0,16 de V (64 % del alto de la celda) |
| Triángulos colapsados a un punto de color | 0–3 % |
| Correlación V ↔ altura del vértice, por pieza y celda | −0,5 a −1,0 (típico −0,7 a −0,95) |
| Uso de la franja plana (u > 0,84 de la celda) | 0–3 % de los triángulos |
| UV fuera de 0..1 | ninguno |

Los UV **no son puntos sobre un color**: cada pieza se proyecta dentro de su celda de modo que lo más alto cae en lo claro y lo más bajo en lo oscuro. El degradado es un **sombreado vertical horneado por pieza**, independiente de la luz. Cambiar el color de una pieza es mover sus UV a otra celda o repintar la celda.

## 6. Modularidad: qué se comparte

| Aspecto | Dentro de un pack | Adventurers vs. Skeletons |
|---|---|---|
| Esqueleto | idéntico (41 huesos, mismos nombres, padres y reposo) | idéntico |
| Animaciones | datos idénticos, copiados en cada GLB | mismos 76 nombres; 15 retocados; Skeletons suma 19 |
| Descomposición en piezas | 6 mallas: Head, Body, ArmLeft/Right, LegLeft/Right | 8–9 mallas (+ Eyes, Jaw, Cloak) |
| Caja de las piezas | piernas con la misma caja en los 5 (x ±0,049–0,288; y 0–0,529; solo cambia el largo del pie del Knight); brazos terminan todos en x = ±0,971 | mismas cotas (piernas 0–0,529; brazos hasta ±0,969) |
| Mallas reutilizadas | Rogue y Rogue_Hooded comparten cuerpo, brazos, piernas y accesorios (solo cambia la cabeza); izquierda/derecha suelen tener los mismos conteos y cajas espejadas | Skeleton_Rogue y Skeleton_Warrior comparten brazos |
| Ranuras | `handslot.l/.r`, `head`, `chest` | iguales |
| Textura | una por personaje | una por pack |
| Accesorios | dentro del GLB y además sueltos en `Assets/` (mismos triángulos: `1H_Sword` = `sword_1handed` = 300) | solo sueltos |
| Capa | plano rígido en `chest` | `_Cloak` con skin (chest/spine) o capa rígida |

**Cómo se intercambia**: como cada pieza pesa solo a sus huesos (3.3) y todas comparten esqueleto, una cabeza, torso, brazo o pierna de otro personaje se cuelga del mismo `Skeleton` sin re-skinning; los accesorios se emparentan a la ranura con su transformación local. Los packs gratuitos no traen un GLB de "piezas sueltas" con skin: el intercambio entre personajes hay que hacerlo en el motor *(inferencia a partir de la estructura; no se probó en Godot)*.

Evolución entre packs: Skeletons limpia los nombres de malla, separa las armas del GLB, unifica la textura, agrega un material emisivo y baja a 3 influencias máximas, sin tocar el esqueleto.

## 7. Prototype Bits

**Contenido (72 glTF, un nodo y una malla por archivo salvo el dummy):** 21 `Primitive_*` (cubos, vigas, pilares, pisos, muros, rampas, esquinas, escaleras, vano de puerta y ventana), 7 `Wall*`, 3 `Floor*`, 2 `Pillar_*`, 3 `Door_*`, 3 `Cube_Prototype_*`, 3 `Barrel_*`, 3 `Box_*`, 2 `Can_*`, 3 `Coin_*`, 4 `Pallet_*`, 3 `table_*`, 14 `target*` y `Dummy_Base`.

| Familia | Tamaño (x, y, z) | Tris | Pivote |
|---|---|---|---|
| `Primitive_Cube` / `_Cube_Small` | 4×4×4 / 2×2×2 | 12 | centro de la base |
| `Primitive_Wall` / `_Half` / `_Short` | 4×4×1 / 2×4×1 / 4×2×1 | 12 | centro de la base |
| `Primitive_Floor` / `_Beam` / `_Pillar` | 4×1×4 / 4×1×1 / 1×4×1 | 12 | centro de la base |
| `Primitive_Slope*`, `_Stairs` | 4×4×4 (`_Stairs_Half` 2×2×4) | 6–18, escalera 68 | centro de la base (la media escalera, en una esquina) |
| `Primitive_Doorway` / `_Window` | 4×4×1 | 28 / 32 | centro de la base |
| `Wall`, `Wall_Doorway`, `Wall_Window_*` | 4×4×0,53 (z de −0,25 a +0,28) | 96–288 | centro de la base, plano del muro |
| `Floor`, `Floor_Dirt`, `Pallet_Large` | 4×0,5×4 | 20–132 | centro de la base |
| `Door_A/B` | 1,6×2,8×0,55 | 167–392 | **en la bisagra** (x mínimo = 0) |
| `Pillar_A/B` | 0,6 / 1,0 de lado × 4,1 | 44 | centro de la base |
| `table_medium` / `_long` | 2×0,8×1,5 / 3×1×1,5 | 152 | centro de la base |
| `Box_A/B/C` | 0,46–0,8 de lado | 56–98 | centro de la base |
| `Can_A/B` | 0,3×0,48×0,3 | 208 | centro de la base |
| `Barrel_*`, `Coin_*` | 1×1×1 / 1×1×0,35 | 384 / 236 | **centro del volumen** (ruedan o giran) |
| `target`, `target_pieces_A–F` | 1×1×0,2 | 120; piezas 20–40 | las 6 piezas comparten el origen del blanco entero |
| Versiones `_Decorated` | igual base | 288–3.130 | igual base |
| `Dummy_Base` | 1,94×2,20×0,99 | 2.454 (6 mallas) | suelo |

- **Grilla de 4 u** con medios (2) y cuartos (1). El personaje (2,19 u) mide el 55 % de un módulo de muro; la puerta (1,6 × 2,8 u) mide 1,28× la altura del personaje.
- **Dos niveles de acabado con la misma huella**: `Primitive_*` son cajas de 12 triángulos, 100 % aristas duras, una celda de color. `Wall`/`Floor`/`Door` ocupan la misma huella con biseles y aristas mixtas (duras con mínimo 39–45°). Se puede bloquear un nivel con primitivas y reemplazarlas una a una.
- **Variantes por letra** (`Barrel_A/B/C`, `Coin_A/B/C`): misma malla (384 tris, mismas dimensiones), cambia solo la celda de color.
- **Decorados como composición**: `Pallet_Small_Decorated_B` (3.130 tris) y `table_medium_Decorated` (900) son la pieza base con props fusionados en una malla.
- **Rompibles**: `target_pieces_A–F` son fragmentos cerrados que, colocados en el mismo origen, reconstruyen `target`.
- **El dummy es un personaje sin esqueleto**: jerarquía rígida `Dummy_Base → Dummy_Body → {ArmLeft, ArmRight, Head, Target}` con las mismas cotas que los personajes (brazos hasta ±0,971, cabeza hasta 2,197, torso 0,376–1,248). Las proporciones del rig son un estándar del estudio completo, no de un pack.
- **Atlas**: la textura de prototipo usa las dos filas superiores como celdas de degradado 128×256 y el resto como zonas con dibujo (grilla azul, diana). Las piezas usan 1–10 celdas.

**Qué enseña para props urbanos y vehículos modulares**
1. Fijar una grilla y derivar todo de ella (módulo, medio, cuarto); muros con el pivote en el plano y el centro de la base.
2. Pivote según el uso: base para lo que se apoya, centro para lo que rueda, bisagra para lo que abre, origen común para fragmentos.
3. Dos niveles (primitiva de 12 tris → pieza con bisel) sobre la misma huella.
4. Variantes de color sin geometría nueva; decorados como composición de piezas existentes.
5. Presupuesto: módulo estructural 12–300 tris; prop simple 50–400; composición decorada 900–3.100.
6. No hay vehículos ni ruedas en estos packs: para autos y buses solo se pueden extrapolar las reglas de pivote y de grilla *(inferencia)*.

## 8. Página de animaciones de itch *(leído; no descargado)*

- Licencia CC0. Versión 1.1 (devlog del 10-12-2025). "161 Humanoid animations" en la lista de características y "150+" en la sección de versiones.
- Dos rigs: **Rig_Medium** (personajes normales, "100+" animaciones) y **Rig_Large** (personajes grandes, "25+" o "23" según la imagen). Un tercer rig aparece solo como "planes futuros".
- Organización en **sets por categoría**: General; Movement (las imágenes de Rig_Large separan "Movement Basic" y "Movement Advanced"); Combat Melee; Combat Ranged (incluye magia); Simulation; Special (versiones de esqueleto); Tools (cavar, pescar, martillar, picar, ganzúa).
- Formatos FBX y glTF. La versión SOURCE trae un `.blend` por set con un rig de control básico.
- Para personajes ajenos recomienda el retargeting del motor, advirtiendo que puede verse mal en otras proporciones.
- La página **no declara**: cantidad de huesos, fps, root motion, conteo por categoría, nombres de archivo ni compatibilidad con Mixamo.

Comparado con los GLB medidos: la librería pasó de "clips copiados dentro de cada personaje" (2023–2024) a "sets de animación separados por rig y categoría". Es la corrección directa del problema medido en 4.1.

## 9. Síntesis accionable

### 9.1 Decisiones que hacen estos assets consistentes y ampliables

1. **Un esqueleto único e inmutable** para todos los personajes y packs; lo nuevo se agrega sin tocarlo.
2. **Cotas fijas de pieza** (dónde termina el brazo, altura de la entrepierna, base del cuello): un personaje nuevo es geometría nueva dentro de la misma caja.
3. **Piezas que solo pesan a sus propios huesos** y articulaciones grandes resueltas por intersección de volúmenes cerrados, no por deformación.
4. **Cabeza y accesorios rígidos** (1 hueso), colgados de ranuras con nombre.
5. **Un material y una paleta** por personaje o por pack; el color y el sombreado vertical viven en la paleta, no en la malla ni en la luz.
6. **Normales mixtas**: superficies suaves con aristas duras elegidas; volumen redondeado con pocos polígonos.
7. **Vocabulario de animación con gramática** (equipamiento + tipo + acción + variante; tríos de transición; gerundio = loop; `_Pose`).
8. **Clips in-place a 30 fps con duraciones en múltiplos de 4 cuadros** y loops exactos.
9. **Pivotes por función** y **grilla única** en el entorno.
10. **Variantes baratas**: recolor por celda, `_A/_B/_C`, `_Decorated` por composición.

Errores visibles que conviene no repetir: animaciones duplicadas en cada archivo (> 95 % del peso), 18 huesos de control exportados y animados sin deformar nada, accesorios todos visibles dentro del GLB, nombres de malla por defecto, mezcla de mayúsculas y minúsculas entre familias.

### 9.2 Adoptar / adaptar / no corresponde

Contexto nuestro: Godot 4.3 Mobile, contenido procedural en GDScript, estilo facetado sin texturas (`docs/ART_DIRECTION.md`), rig propio de 18 huesos con nombres de `SkeletonProfileHumanoid`, animaciones procedurales, humano de 1,8 m.

| Tema | Veredicto | Qué hacer |
|---|---|---|
| Esqueleto único para todos los personajes (humanos, ranas, ratas) | **Adoptar** | Un solo `rig-humanoid`; las especies cambian mallas y proporciones de pieza, no huesos. |
| Piezas con pesos solo a sus huesos; hombro y cadera por intersección | **Adoptar** | Generar Head, Body, ArmL/R, LegL/R como mallas separadas y cerradas; brazo 100 % `UpperArm` en el arranque, sin peso de `Chest`. |
| Cotas fijas de pieza | **Adoptar** | Documentar en la biblia las cotas en fracción de altura (hombro, entrepierna, muñeca, base de cabeza) y validarlas en `assetctl validate`. |
| Cabeza rígida de 1 hueso | **Adoptar** | Cabezas de rana/rata/humano intercambiables sobre `Head`; rasgos como volúmenes intersectados. |
| Ranuras de accesorios | **Adaptar** | Nuestro perfil no tiene `handslot`: usar `BoneAttachment3D` con nombre (`slot_hand_l/r`, `slot_head`, `slot_back`, `slot_hip`) y offset fijo desde `Hand`/`Head`/`Chest`. KayKit no tiene espalda ni cadera; nosotros las necesitamos (mochilas, radios). |
| Mapeo de huesos | **Adaptar** | KayKit `hips/spine/chest/head/upperarm/lowerarm/hand/upperleg/lowerleg/foot` ↔ nuestros `Hips/Spine/Chest/Head/…`. KayKit no tiene `Neck` (nosotros sí); nosotros no tenemos `wrist` ni `toes`: repartir sus pesos en `LowerArm`/`Hand` y `Foot`. |
| Pesos de codo/rodilla con 2 anillos flanqueando | **Adoptar** | 76/24 y 20/80 a cada lado de la articulación, mezcla en ±5 % de H; máximo 2–3 influencias. |
| Máximo de influencias | **Adoptar** | Límite 3 (lo que usa Skeletons); cabeza y accesorios, 1. |
| Huesos IK/control en el skin | **No corresponde** | Nuestras animaciones son procedurales; el IK, si lo hay, se calcula en runtime y no vive en el esqueleto. |
| Paleta 8×4 con degradado | **Adaptar** | No usamos texturas. Mantener la idea (paleta cerrada de ≤32 colores con nombre + sombreado vertical por pieza), implementada con colores de `LP.mat` y, si se autoriza, un degradado por altura en vértices o en el shader. Requiere decisión de dirección de arte. |
| Un material por personaje | **Adaptar** | Con color por material no se llega a 1; apuntar a ≤4–6 materiales por personaje fusionados con `bake()`, o color por vértice para volver a 1. |
| Normales mixtas suaves/duras | **No corresponde** (hoy) | Nuestra dirección de arte es facetada por derivadas. Tenerlo presente: el volumen redondeado de KayKit depende de las normales suaves; con facetado hay que lograrlo con silueta. |
| Silueta chibi de 2 cabezas | **No corresponde** (copiar) / **Adaptar** (principio) | No copiar proporciones. Sí definir las nuestras como tabla de fracciones de altura, igual que 2.3, y mantenerlas en todos los personajes. |
| Postura base con brazos separados y rodillas flexionadas | **Adaptar** | Cuanto más ancho el torso, más separados los brazos en idle. Definir ángulo de abducción por especie (ranas y ratas anchas: 30–50°). |
| Gramática de nombres de clips | **Adaptar** | Mantener la gramática con nuestro prefijo `anim-` y vocabulario urbano (`Walk_A`, `Run_A`, `Sit_Bench_Down/Idle/StandUp`, `Phone_Idle`, `Hail_Taxi`, `Board_Bus`). |
| Clips in-place y loops exactos | **Adoptar** | El controlador mueve el cuerpo; las animaciones procedurales deben ser periódicas con fase 0 = fase 1. |
| Tiempos y amplitudes de locomoción | **Adaptar** | Usar las fracciones de la tabla 4.3 como punto de partida y escalarlas a piernas más largas (menos ángulo, más zancada). |
| Golpe seco + espera + recuperación lenta | **Adoptar** | Para acciones procedurales, curvas con pico en 2–4 cuadros y el evento de juego en el 25–50 % del clip. |
| Animaciones horneadas en cada GLB | **No corresponde** | Ya somos procedurales; si algún día se hornean, una sola `AnimationLibrary` compartida. |
| Accesorios dentro del archivo del personaje | **No corresponde** | Cada accesorio es su propio asset en `asset-library/`, instanciado en una ranura. |
| Grilla de entorno | **Adaptar** | KayKit usa 4 u con un personaje de 2,19. Elegir módulo en metros (por ejemplo 4 m con medios y cuartos) y documentarlo en `WORLD_DESIGN.md`. |
| Pivotes por función | **Adoptar** | Ya usamos centro de la base; agregar las excepciones: bisagra en puertas (autos, buses, rejas), centro en ruedas y objetos que ruedan, origen común en fragmentos. |
| Dos niveles: primitiva → pieza final con igual huella | **Adoptar** | Encaja con contenido procedural: parámetro `detail` que conserva dimensiones y pivote. |
| Variantes por recolor y `_Decorated` por composición | **Adoptar** | Variantes como parámetros del generador (color, carga), no assets nuevos; taxis, buses RED y vehículos de Carabineros como variantes de un chasis. |
| Material emisivo aparte para luces | **Adoptar** | Un material `Glow` propio para faros, balizas y semáforos. |

### 9.3 Números de referencia recomendados

Las columnas "KayKit" son medidas. La columna "Recomendación" es criterio propio derivado de ellas y de nuestras restricciones (facetado: cada triángulo cuesta 3 vértices, contra ≈0,9 vértices por triángulo en KayKit).

| Parámetro | KayKit (medido) | Recomendación para nosotros |
|---|---|---|
| Personaje, cuerpo completo | 3.900–5.300 tris; 3.200–5.000 vértices | 1.200–1.800 tris (≈3.600–5.400 vértices facetados: mismo costo de vértices) |
| Cabeza / torso / brazo / pierna | 770–1.115 / 1.000–1.230 / 470–600 / 410–480 | ≈30 % / 30 % / 10 % c/u / 10 % c/u del presupuesto |
| Sombrero o casco | 300–830 | 100–300 |
| Accesorio de mano | 150–800 | 50–300 |
| Sección de extremidad | anillo de 14 posiciones | 6–8 lados (dentro del rango 5–12 de la dirección de arte) |
| Anillos por articulación | 2 que la flanquean | 2 |
| Influencias por vértice | máx. 4 (Adventurers), 3 (Skeletons) | máx. 3; rígidos 1 |
| Huesos que deforman | 20 de 41 | nuestros 17–18, todos deforman salvo `Root` |
| Materiales por personaje | 1 (2 con emisivo) | ≤4–6 por color, o 1 con color de vértice |
| Paleta | 32 celdas; 15–19 usadas por personaje; 1–7 por pieza | paleta global ≤32 colores con nombre; ≤8 por personaje; ≤4 por pieza |
| Módulo estructural de entorno | 12–300 tris | 12–300 |
| Prop simple | 50–400 tris | 50–400 |
| Composición decorada | 900–3.100 tris | ≤3.000 |
| Vehículo | sin referencia medida | definir aparte (ver 10) |
| Ciclo de caminar | 1,07 s (2 pasos); rebote 2,5 % H; zancada 18 % H | 0,9–1,1 s; rebote 2–3 % H |
| Ciclo de correr | 0,80 s; rebote 5–7 % H; inclinación 19°; zancada 27 % H | 0,6–0,8 s; rebote 4–6 % H; inclinación 10–20° |
| Idle (respiración) | 1,07 s; 1,1 % H | 1–2 s; ≈1 % H |
| Reacción a golpe | 0,67–0,87 s; pico en 0,07 s | 0,5–0,9 s; pico en ≤0,1 s |
| Inicio / caída de salto | 0,60 / 0,67 s; agachada del 30 % de la altura de cadera | 0,3–0,6 s cada uno |
| Acción de mano (interactuar, recoger) | 1,30 s; contacto ≈0,5 s | 1,0–1,3 s; evento en 35–40 % |
| Golpe o lanzamiento | 0,93–1,63 s; impacto en 23–53 % | 0,8–1,2 s; impacto en 25–50 % |
| Esquive | 0,40 s | 0,3–0,4 s |
| Sentarse / pararse | 0,80 s cada uno; idle sentado 3,6 s | 0,8 s; idle 3–4 s |
| Muestreo si se hornea | 30 fps, lineal, sin escala | 30 fps |

## 10. No verificado

- **Pack de animaciones de itch**: no se descargó. No se sabe si Rig_Medium es este mismo esqueleto de 41 huesos, cuántos huesos tiene, su fps, si trae root motion ni el conteo por categoría. La página da cifras distintas entre sí (161 / 150+; Rig_Large 25+ / 23) y dos precios para SOURCE (14,99 y 7,49 USD).
- **FBX y OBJ**: no analizados (pueden diferir en escala, ejes o nombres).
- **Versiones EXTRA y SOURCE** (personajes adicionales como druid y engineer; archivos .blend): no analizadas.
- **Importación en Godot y en Blender**: no se importó ni se renderizó ningún archivo; todo sale del análisis numérico del glTF y de la imagen `contents.png` de cada pack. No se comprobó el retargeting a `SkeletonProfileHumanoid` ni el intercambio de piezas en el motor.
- **Aristas duras marcadas a mano**: inferencia a partir del solapamiento de ángulos; el glTF no guarda esa información.
- **Función de los huesos de control/IK**: solo se conocen nombres, jerarquía y que se animan; las restricciones de Blender no se exportan.
- **Propósito de la franja plana** de cada celda de paleta: se midió que casi no se usa; su intención es desconocida.
- **Velocidades de desplazamiento**: estimadas desde la zancada (clips in-place); no hay dato del autor.
- **Qué huesos difieren** en los 15 clips retocados entre Adventurers y Skeletons: solo se midió que difieren (hasta 20–34° en algún canal).
- **Tamaño del JSON** del GLB (≈2,2 MB): medido re-serializando el JSON, no el chunk original.
- **Lados de cilindros** en accesorios y props: solo se contaron anillos en brazos y piernas; para el resto se reportan triángulos totales.
- **Vehículos**: ninguno de los tres packs contiene vehículos; no hay números de referencia medidos para autos o buses.
