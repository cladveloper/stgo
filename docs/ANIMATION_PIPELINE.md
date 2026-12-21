# Pipeline de animación

Cómo crear y modificar animaciones de personajes. Reproducción y mezcla en el juego: [systems/ANIMATION_SYSTEM.md](systems/ANIMATION_SYSTEM.md). Vehículos: sección "Animación de vehículos" de [VEHICLE_PIPELINE.md](VEHICLE_PIPELINE.md).

## Arquitectura

| Pieza | Archivo | Rol |
|---|---|---|
| Clips | `asset-library/animations/anim-humanoid-locomotion-01/source/generator.gd` | 45 clips procedurales en una `AnimationLibrary` |
| Clips externos | `asset-library/animations/anim-kaykit-gestures-01/animations.tres` | 4 clips de KayKit retargeteados (`kk_*`) |
| Conjunto | `scripts/character/animation_set.gd` | Une ambos; lo usan el animador, el estudio y el control de calidad |
| Capas procedurales | `scripts/character/prop_carry.gd`, `bone_dynamics.gd`, `face_blink.gd` | Agarre y uso de objetos, pelo dinámico y pestañeo, encima de cualquier clip |
| Mezcla | `scripts/character/character_animator.gd` | `AnimationTree`: locomoción + capa de acciones |
| Decisión | `scripts/player.gd`, `scripts/combat/…`, `scripts/npc/…` | Qué clip suena (única fuente de verdad del estado) |

**Un esqueleto, una biblioteca, todos los personajes.** Ninguna animación es de un personaje en particular ni crea geometría.

## Cómo está hecho un clip

```gdscript
const CLIPS := [["wave", 1.2, false, 13], …]        # nombre, duración (s), loop, cantidad de keys
static func _pose(clip, u) -> Dictionary:            # u = 0…1
    "wave":
        var up := {"RightUpperArm": Vector3(-20, 0, -122), …, "hips_offset": Vector3(0.02, 0, 0)}
        return _keys(u, [[0.0, {}], [0.16, up], [0.84, up], [1.0, {}]])
```

- Una pose es `{hueso: Vector3(grados X, Y, Z), "hips_offset": Vector3}`. `{}` = reposo.
- `_keys(u, [[t, pose], …])` interpola poses clave con suavizado. Los ciclos (caminar, correr) son funciones (`_gait`).
- Poses base reutilizables: `GUARD`, `AIR`, `CROUCH`, `SLIDE`; se combinan con `.merged({…}, true)`.
- Todos los clips tienen las mismas pistas (rotación de 17 huesos + posición de `Hips`), así ningún crossfade deja huesos colgando.
- La posición de `Hips` es absoluta (reposo 0,92 + `hips_offset`): por eso todos los personajes comparten las alturas de pierna del rig.
- Rotaciones grandes (mortal, giros) van en `Hips`; el cuerpo físico nunca rota.

## Catálogo de clips

| Grupo | Clips |
|---|---|
| Locomoción | `idle`, `walk`, `run`, `crouch_idle`, `crouch_walk`, `slide` |
| Aire | `jump`, `double_jump_flip`, `fall` |
| Aterrizajes | `landing_light`, `landing`, `landing_heavy`, `dodge_roll` |
| Combate | `punch_right`, `punch_left`, `kick`, `critical_strike`, `run_punch`, `air_punch`, `air_spin_kick`, `slide_kick`, `rising_uppercut`, `hit_reaction` |
| Golpes fuertes y remates | `hook`, `elbow`, `knee`, `backfist`, `roundhouse`, `hammer`, `sweep`, `shoulder_charge`, `dive_kick` |
| Ratas | `zombie_idle`, `zombie_walk`, `claw_swipe`, `swing`, `stab`, `throw`, `howl`, `pounce`, `death` |
| Contexto | `drive_sit`, `interact`, `turn_180`, `attention` (firme de guardia, en bucle) |
| Gestos | `wave` |
| Retargeteados de KayKit | `kk_cheer`, `kk_pickup`, `kk_use_item`, `kk_sit_chair` |

Quién dispara cada gesto:

| Clip | Disparador |
|---|---|
| `wave` | Las ranas, cuando el jugador pasa a menos de 3,2 m (`office_worker.gd`) |
| `run` (NPC) | Ranas que huyen al ser golpeadas (`office_worker.gd`); carabineros que persiguen tras un golpe (`carabinero_npc.gd`) |
| `punch_right` (NPC) | Contraataque de un carabinero golpeado por el jugador (`carabinero_npc.gd`) |
| `interact` | El jugador al subir a un vehículo (`vehicle_interaction.gd` → `player.play_gesture`) |
| `turn_180` | El jugador al invertir la marcha corriendo (`player.gd`) |
| `attention` | NPC de guardia (`chr-carabinero-guard-01`): `animator.set_locomotion("attention", 1.0)` |
| `kk_cheer` | El jugador un momento después de derrotar a un enemigo, si quedó quieto |
| `kk_pickup`, `kk_use_item`, `kk_sit_chair` | Disponibles como acciones; **ningún sistema los dispara todavía** |

## Capas procedurales (no son clips)

Corren después de la animación, en este orden:

1. **Agarre y uso de objetos** (`prop_carry.gd`, `SkeletonModifier3D`): mezcla los huesos del brazo hacia la pose de agarre del objeto y, cada tanto y con el personaje quieto, hacia su pose de uso (sorbo de café, leer la planilla, mirar la hora). Quien controla al personaje puede poner `weight = 0` (las ratas lo hacen al golpear). Poses en `HOLDS` de `scripts/kit/character_props.gd`.
2. **Huesos dinámicos** (`bone_dynamics.gd`, `SkeletonModifier3D`): huesos `Dyn_*` sin pistas de animación, simulados como péndulos amortiguados con gravedad, resorte hacia el reposo, límite de ángulo y choque con esferas del cuerpo. Los pide una pieza con `KC.dyn(c, nombre, padre, origen, punta, opciones)`.
3. **Pestañeo** (`face_blink.gd`): muestra un instante la malla oculta `Lids`; `squint(s)` cierra los ojos al recibir un golpe.

## Lenguaje de movimiento

Expresivo, ágil y legible; nunca robótico. Reglas (los números de KayKit son referencia, [research/KAYKIT_STUDY.md](research/KAYKIT_STUDY.md) §4):

1. **Pose a pose**: anticipación corta → acción rápida → sostén → recuperación. El golpe ocurre entre el 25 % y el 50 % del clip y dura 2–4 cuadros.
2. **Nada parte ni termina en seco**: una pose de anticipación en sentido contrario antes de la acción (`ready` antes de `reach`).
3. **Todo el cuerpo participa**: un gesto de brazo lleva giro de pecho, inclinación de cabeza y cambio de peso en la cadera.
4. **Asimetría**: evitar poses espejo; ladear cabeza, adelantar un hombro.
5. **Duraciones**: golpes 0,3–0,55 s; aterrizajes 0,18–0,45 s; gestos 0,7–1,2 s; caminar 0,85 s por ciclo; correr 0,6 s.
6. **Ciclos**: la última key repite la primera; rebote de cadera 2–7 % de la altura; brazos en contrafase.
7. **Silueta**: la pose extrema debe leerse en negro contra el fondo.

## Recetas

### Agregar un clip
1. Agregar `["nombre", duración, loop, keys]` a `CLIPS` y su rama en `_pose()`.
2. Si es una acción de un disparo, agregarlo a `ACTIONS` en `character_animator.gd`; si es un estado de locomoción, a `LOCO_STATES` (y un crossfade en `XFADE_INTO` si hace falta).
3. Mirarlo en varias fases y en más de un personaje:
   `tools/qa/studio.sh /tmp/a.png --asset=chr-bernardo-01,chr-frog-office-01 --anim=<clip> --t=<s> --yaw=-30`
4. `assetctl.py export anim-humanoid-locomotion-01` (regenera `animations.tres` y la hoja de poses).
5. `assetctl.py qa` (reproduce **todos** los clips en **todos** los personajes y mide que no bajen del suelo).
6. Conectarlo: `animator.play_action("nombre")` o `animator.set_locomotion("nombre", velocidad)` desde el sistema que decide.
7. Documentar aquí y en [systems/ANIMATION_SYSTEM.md](systems/ANIMATION_SYSTEM.md).

### Modificar un clip
Editar su rama en `_pose()`. Revisar en el estudio, correr `qa` y las pruebas de juego (`--capture=x`): varias miden tiempos y estados de animación.

### Retargeting de clips externos (KayKit)
Implementado y verificado en `tools/godot/retarget_kaykit.gd` (no necesita ventana):

```sh
$GODOT --headless --path . --script tools/godot/retarget_kaykit.gd -- \
    --glb=res://asset-library/animations/anim-kaykit-gestures-01/source/kaykit/Mage.glb \
    --clips=Cheer:kk_cheer,PickUp:kk_pickup,Use_Item:kk_use_item,Sit_Chair_Idle:kk_sit_chair \
    --out=res://asset-library/animations/anim-kaykit-gestures-01/animations.tres
# --list imprime los 76 clips del GLB
```

- Convierte por rotación global respecto del reposo y corrige la diferencia de pose de reposo (KayKit en T, el rig del juego con los brazos colgando); reescala la altura de la cadera.
- **Se verifica solo**: compara cuadro a cuadro la dirección de brazos y piernas con el original y falla sobre 12°. Los cuatro clips actuales dan 10,2° de error máximo (por la diferencia de proporciones entre esqueletos).
- El clip nuevo queda disponible como acción con su nombre (`animation_set.gd` lo agrega solo).
- No sirve tal cual para otros esqueletos: hay que cambiar la tabla `MAP`. Clips con desplazamiento de raíz (`Dodge_*`) no se han probado.
