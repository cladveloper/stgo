# Sistema de animación

## Piezas

| Pieza | Asset / archivo | Rol |
|---|---|---|
| Esqueleto | `rig-humanoid-01` | 18 huesos con nombres de `SkeletonProfileHumanoid`; mira a +Z |
| Modelo | `chr-*` (kit de personajes) | Malla única con pesos mezclados en codos, rodillas y cintura |
| Clips | `anim-humanoid-locomotion-01` | `AnimationLibrary` de 45 clips, más 4 retargeteados de KayKit (`scripts/character/animation_set.gd` los une) (fuente: `source/generator.gd`; exportada a `animations.tres`) |
| Mezcla | `scripts/character/character_animator.gd` | `AnimationTree` (PlayerAnimationController) |
| Estado | `scripts/player.gd` | Decide qué clip de locomoción se muestra |
| Ataques | `scripts/combat/player_combat_controller.gd` | Dispara clips de acción |

Un solo esqueleto y una sola biblioteca para todos los personajes. Cómo agregar o modificar clips: [../ANIMATION_PIPELINE.md](../ANIMATION_PIPELINE.md). Ninguna animación crea geometría.

## Clips

| Tipo | Clips |
|---|---|
| Ciclos | `idle` 3.0 s, `walk` 0.85 s (nativo 4 m/s), `run` 0.6 s (nativo 8 m/s), `fall` 0.6 s, `crouch_idle` 2.0 s, `crouch_walk` 0.9 s (nativo 2 m/s), `slide` 0.5 s |
| Aire | `jump` 0.45 s (agacharse → extensión total → recoger), `double_jump_flip` 0.5 s (mortal: Hips 360° en X) |
| Aterrizajes | `landing_light` 0.18 s, `landing` 0.3 s, `landing_heavy` 0.45 s (tres apoyos), `dodge_roll` 0.4 s (también rueda al aterrizar de un doble salto rápido) |
| Mobs y contexto | `zombie_idle`, `zombie_walk`, `claw_swipe`, `death`, `drive_sit`, `attention` (firme de guardia), `interact`, `turn_180`, `wave` (los tres últimos aún sin disparador en el juego) |
| Combate | `punch_right`, `punch_left`, `kick`, `critical_strike` (giro 360° en Y), `hit_reaction`, `run_punch`, `air_punch`, `air_spin_kick`, `slide_kick`, `rising_uppercut` |

### Cómo se generan

`_pose(clip, u)` devuelve grados por hueso más `hips_offset`.
- Los ciclos son funciones: `_gait()` para caminar y correr (zancada, rodilla, brazos en contrafase, rebote, inclinación, altura).
- Los one-shots se arman con `_keys()`: poses clave interpoladas con suavizado.
- Hay poses base reutilizables: `GUARD`, `AIR`, `CROUCH`, `SLIDE`.
- `_clip()` muestrea N keys con interpolación cúbica.
- Todos los clips tienen **las mismas pistas** (17 rotaciones más la posición de `Hips`), para que ningún crossfade deje huesos colgados.
- Las alturas de cadera del agachado y del deslizamiento se calcularon con el largo de los huesos, para que los pies no atraviesen el suelo.
- Las rotaciones grandes (mortal, giros) van en `Hips`: son solo visuales, el controlador no rota.

### Reproducción y retarget

- **Retarget**: los nombres de huesos siguen el perfil humanoide de Godot. Un clip externo (por ejemplo, de Mixamo) se puede importar con `BoneMap` + `SkeletonProfileHumanoid` y agregar a la misma biblioteca.
- **Reproducir el preview**: `tools/export_assets.sh anim-humanoid-locomotion-01` regenera `animations.tres` y una hoja de 9 poses en `preview.png`.

## AnimationTree

```
state (Transition) ─ move_speed (TimeScale) ─┐
                                             shot (OneShot) ─ output
action (Transition) ─ action_speed (TimeScale) ┘
```

- **Locomoción**:
  - `player.gd::_update_animation()` mapea el estado de movimiento a un clip y llama a `set_locomotion(clip, speed_scale)`.
  - `speed_scale` sincroniza los pies con la velocidad (walk, run, crouch_walk).
  - El crossfade depende del clip de destino (`XFADE_INTO`): rápido hacia esquiva, aterrizajes, salto y deslizamiento (0.06–0.1 s); más lento hacia run (0.2 s); 0.16 s por defecto.
- **Acciones**:
  - `play_action(clip, speed)` cambia `action` y dispara el `OneShot` (fundido de entrada 0.05 s, de salida 0.12 s).
  - La locomoción sigue corriendo debajo, así que al terminar un golpe se vuelve sin salto de pose al estado actual (correr, caer, deslizarse).
  - `cancel_action()` hace un fade-out (al esquivar, saltar o aterrizar).
  - En estado FLOW, `action_speed` = 1.12.
- **Por qué AnimationTree**: los ataques tienen que superponerse a cualquier locomoción y volver a ella sin cortes. Con el `AnimationPlayer` y crossfades anterior, un golpe reemplazaba el estado de locomoción. El árbol mantiene ambas capas.

## Aterrizajes contextuales

El controlador elige el clip según la altura de caída (velocidad de impacto), la velocidad horizontal, la acción previa (doble salto, ataque aéreo) y si Ctrl está presionado. Ver [PLAYER_MOVEMENT.md](PLAYER_MOVEMENT.md#aterrizajes-contextuales-_on_landed).

## Inclinación procedural

`player.gd::_update_lean()` inclina el modelo completo hacia adelante al acelerar y hacia el lado de la curva al girar (≤ 10°), solo al caminar o correr. Es independiente de los clips.
