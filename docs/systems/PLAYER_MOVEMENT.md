# Movimiento del jugador

Archivo: `scripts/player.gd` (`CharacterBody3D`). Es la **única fuente de verdad del estado de movimiento**: el animador solo muestra el clip que se le indica, y el combate consulta el estado para elegir el ataque contextual.

## Controles

| Acción | Input (acción de InputMap) | Notas |
|---|---|---|
| Moverse | WASD / flechas (`move_*`) | Relativo a la cámara |
| Correr | Shift (`run`) | |
| Saltar / doble salto | Espacio (`jump`) | El segundo Espacio en el aire hace un mortal |
| Agacharse / deslizarse | Ctrl o C (`crouch`) | Corriendo (≥ `slide_min_speed`) inicia un deslizamiento |
| Esquivar | Clic derecho o K (`dodge`) | Voltereta hacia la dirección del input |
| Golpear | Clic izquierdo o J (`attack`) | Ver [COMBAT_SYSTEM.md](COMBAT_SYSTEM.md) |
| Cambiar de personaje | Tab (`switch_character`) | Bernardo ↔ Eloísa |
| Subir / bajar de un vehículo | E (`interact`) | Ver [VEHICLES.md](VEHICLES.md) |
| Cámara | Mouse (capturado), Z/X, rueda | El primer clic solo captura el mouse; Esc lo libera. Antes era Q/E. |

Las acciones se registran por código en `scripts/main.gd::_setup_input()`.

## Estados

`IDLE, WALK, RUN, CROUCH, SLIDE, JUMP, DOUBLE_JUMP, FALL, LANDING, DODGE, RECOVER`. "Atacando" no es un estado de movimiento: es una capa encima de cualquiera (`PlayerCombatController`).

### Qué interrumpe a cada estado (`INTERRUPTS`)

| Estado | Lo interrumpen |
|---|---|
| idle, walk | move, jump, attack, crouch, dodge |
| run | move, jump, attack, **slide**, dodge |
| crouch | jump, attack, stand, dodge, slide |
| slide | jump, attack, stand |
| jump, fall | double_jump, attack |
| double_jump | attack |
| landing, recover | move, jump, attack, crouch, slide, dodge (nunca bloquean) |
| dodge | jump, attack, slide (después de `dodge_cancel_time`) |

`_can(action)` consulta esta tabla. **Las combinaciones no están programadas**: cualquier secuencia que respete la tabla funciona. Ejemplos:
- correr → deslizarse → saltar;
- correr → saltar → deslizarse al aterrizar (Ctrl presionado al tocar suelo);
- atacar → esquivar → deslizarse (Ctrl presionado al terminar la esquiva);
- agacharse → moverse de lado → soltar Ctrl corriendo.

`get_movement_snapshot()` entrega en todo momento:
- estado y tiempo en el estado;
- velocidad, dirección, velocidad vertical, altura y contacto con el suelo;
- acción de combate en curso;
- acciones que interrumpen el estado actual y si queda doble salto disponible.

## Física y continuidad del impulso

| Situación | Comportamiento |
|---|---|
| Suelo | `move_toward` hacia la velocidad pedida con `acceleration`. Los golpes multiplican la velocidad por su `move_factor` (frenan, no congelan). |
| Aire | **Se conserva la velocidad que se traía**: el input orienta con `air_acceleration`, sin frenar a `walk_speed`. Sin input solo actúa `air_drag`. |
| Salto | Conserva la velocidad horizontal (carrera, deslizamiento o esquiva). Coyote time y buffer de salto. |
| Doble salto | `double_jump_velocity` vertical y ×`double_jump_momentum` horizontal (tope: 1.2 × `run_speed`). Uno por despegue; se repone al tocar suelo. |
| Deslizamiento | Arranca con la velocidad actual ×`slide_boost`. Fricción `slide_friction`; la gravedad a lo largo de la pendiente acelera cuesta abajo (normal del suelo). Giro limitado a `slide_steer` rad/s. Termina bajo `slide_end_speed` o al soltar Ctrl. |
| Fin del deslizamiento | Con Ctrl → agachado; corriendo con Shift y velocidad → run; si no → recover. |
| Esquiva | `dodge_speed` en la dirección del input (o al frente) + `dodge_keep` × velocidad previa. Pierde impulso en el último 40 %. Corta un golpe ya pasado su punto de cancelación. |
| Cápsula | 1.8 m de pie; 1.1 m agachado, deslizándose o esquivando. |
| Inclinación | El modelo se inclina hacia adelante al acelerar y hacia la curva al girar (solo visual, máx. ~10°). |

El mortal y la voltereta rotan el hueso `Hips`. El `CharacterBody3D` nunca rota, y su orientación de juego es `_model.rotation.y`.

## Aterrizajes contextuales (`_on_landed`)

| Condición (en orden) | Resultado |
|---|---|
| Ctrl + velocidad ≥ `slide_min_speed` | Deslizamiento |
| Ctrl | Agachado (listo para el contraataque) |
| Venía del doble salto, sin ataque aéreo, impacto < pesado: con velocidad > 4.5 m/s | `dodge_roll`: rueda y sigue corriendo |
| (lo mismo, más lento) | `landing` medio |
| Hubo ataque aéreo o impacto ≥ `landing_heavy_speed` | `landing_heavy` (tres apoyos, ×0.3 de velocidad) → recover |
| Impacto ≥ `landing_medium_speed` y velocidad baja | `landing` (×0.6) → recover |
| Resto (incluye aterrizar corriendo) | `landing_light`, sin frenar |

## Parámetros (`@export`)

| Grupo | Parámetro | Valor |
|---|---|---|
| Suelo | `walk_speed` / `run_speed` / `crouch_speed` | 4 / 8 / 2 m/s |
| | `acceleration` | 30 m/s² |
| | `run_hysteresis` | 0.4 m/s |
| Salto | `jump_velocity` / `double_jump_velocity` | 5 / 6 m/s |
| | `double_jump_momentum` | 1.15 |
| | `coyote_time` / `jump_buffer_time` | 0.1 / 0.12 s |
| | `air_acceleration` / `air_drag` | 14 / 1.5 m/s² |
| Deslizamiento | `slide_min_speed` / `slide_boost` / `slide_max_speed` | 5.5 m/s / 1.1 / 12 m/s |
| | `slide_friction` / `slide_end_speed` / `slide_steer` | 6 m/s² / 2.2 m/s / 1.6 rad/s |
| Esquiva | `dodge_speed` / `dodge_keep` / `dodge_time` | 9 m/s / 0.35 / 0.4 s |
| | `dodge_cancel_time` / `dodge_cooldown` | 0.22 / 0.5 s |
| Aterrizaje | `landing_medium_speed` / `landing_heavy_speed` / `recover_time` | 5 / 9 m/s / 0.15 s |
| Cámara | `mouse_sensitivity` / `key_turn_speed` | 0.004 / 2.2 |

## Señales

`movement_event(kind)` (`jump`, `double_jump`, `land`, `slide`, `dodge`; la usa la cadena de flujo del combate) y `state_changed(from, to)`.

## Decisión: dash

El "dash opcional" del pedido de combate quedó cubierto por la **esquiva** (voltereta direccional), que conserva parte del impulso y se integra con la tabla de interrupciones. No se agregó un dash separado: sería una segunda acción casi idéntica.
