# Sistema de combate

Combate cuerpo a cuerpo por clics, con combos por ritmo, ataques según el contexto de movimiento, un medidor de flujo con críticos por timing y cadenas que premian alternar movimiento y golpes.

## Módulos

| Archivo | Responsabilidad |
|---|---|
| `scripts/combat/player_combat_controller.gd` | **PlayerCombatController**. Elige el ataque según el contexto, lleva el tiempo del ataque (cuadros activos, cancelación), aplica los impulsos, detecta golpes y da feedback. Tiene todos los `@export`. |
| `scripts/combat/combo_manager.gd` | **ComboManager**. Lógica pura: buffer de input, ventana de combo, paso actual y reinicio. |
| `scripts/combat/combat_flow_meter.gd` | **CombatFlowMeter**. Valor, decaimiento, estados LOW/FLOW/CRITICAL y ventana de crítico. |
| `scripts/combat/attack_hitbox.gd` | **AttackHitbox**. Consulta de esfera al espacio físico (sin nodos) y un golpe por objetivo por ataque. |
| `scripts/combat/attack_library.gd` | Datos de cada ataque y secuencias por contexto. |
| `scripts/combat/combat_hud.gd` | **CombatHUD**. Medidor azul compacto abajo a la izquierda. |
| `scripts/character/character_animator.gd` | **PlayerAnimationController** (ver [ANIMATION_SYSTEM.md](ANIMATION_SYSTEM.md)). |
| `scripts/player.gd` | **PlayerMovement** (ver [PLAYER_MOVEMENT.md](PLAYER_MOVEMENT.md)). |

El daño y los cuadros activos se calculan en el controlador con tiempo de juego. La animación solo se dispara, así que **el daño no depende de la reproducción**.

## Input

- **Clic izquierdo** (o **J**): acción `attack`, golpe **liviano** ("L").
- **Q**, **L** o **clic central**: acción `heavy`, golpe **fuerte** ("H"): más lento, más daño, más empuje.
- El primer clic con el mouse libre solo lo captura y no golpea.
- Durante un golpe:
  - el salto queda en buffer hasta el punto de cancelación;
  - la esquiva corta el golpe si ya pasó ese punto.

## Combos por ritmo (`ComboManager`)

- Un clic queda en buffer `input_buffer` s (0.3). Si llega durante un ataque, se ejecuta en el **punto de cancelación** de ese ataque.
- Al terminar un ataque hay `combo_window` s (**0.45**) para encadenar. Si se pasa la ventana, el combo vuelve al paso 1.
- Máximo `max_combo` (**4**) golpes; después se reinicia. Un golpe marcado `ender` (remate) también cierra el combo.
- Cada clic lleva su botón; `ComboManager.history` guarda los del combo en curso (p. ej. `"LLH"`).
- El contexto lo fija el primer golpe. Si se pasa del suelo al aire (o al revés), el combo se reinicia.

## Ataques por contexto y botón (`AttackLibrary.CHAINS`, `BRANCHES`, `pick()`)

El golpe del paso *n* sale de `CHAINS[contexto][botón][n - 1]`, salvo que la historia de botones tenga una **rama** en `BRANCHES`. Mezclar livianos y fuertes en cualquier paso da combos distintos: hay 30 secuencias de 1 a 4 golpes solo en el suelo.

| Contexto | Cuándo | Livianos (L) 1 → 4 | Fuertes (H) 1 → 4 |
|---|---|---|---|
| `ground` | En el suelo, quieto o caminando | `punch_right` → `punch_left` → `kick` → `roundhouse` | `hook` → `elbow` → `knee` → `hammer` |
| `run` | A velocidad de carrera | `run_punch` → `punch_left` → `kick` → `roundhouse` | `shoulder_charge` → `elbow` → `knee` → `hammer` |
| `crouch` | Agachado | `rising_uppercut` → `punch_left` → `kick` → `roundhouse` | `sweep` → `elbow` → `knee` → `hammer` |
| `air` | En el aire tras un salto (1 por salto) | `air_punch` | `dive_kick` |
| `air_double` | Tras el doble salto (1) | `air_spin_kick` | `dive_kick` |
| `slide` | Deslizándose | `slide_kick` | `slide_kick` |

Ramas (historia completa → golpe): `HL`, `LHL`, `LLHL` → `backfist` (revés girando: cambiar de fuerte a liviano); `HHL` → `roundhouse`; `HLH`, `LHH` → `knee`; `HLL` → `kick`.

| Golpe nuevo | Qué es | Para qué sirve |
|---|---|---|
| `hook` | Gancho abierto de arco amplio | Abre el combo pesado; pega a los lados |
| `elbow` | Codazo entrando con un paso | Corto y rápido; acorta distancia |
| `knee` | Rodillazo ascendente | Golpe 3 pesado |
| `backfist` | Revés con giro completo | Golpea alrededor; castiga a quien rodea |
| `roundhouse` | Patada circular alta | **Remate** liviano (cierra el combo) |
| `hammer` | Martillo a dos manos | **Remate** pesado (el de más daño: 34) |
| `sweep` | Barrido bajo en círculo | Desde agachado; radio 1,35 m |
| `shoulder_charge` | Embestida con el hombro | Corriendo; conserva la velocidad y empuja 9 |
| `dive_kick` | Patada en picada | En el aire; baja a 7 m/s |

Para agregar un golpe: clip en la biblioteca de animaciones, entrada en `ATTACKS` (los cuadros activos deben calzar con la pose de impacto del clip), su lugar en `CHAINS` o `BRANCHES`, registrarlo en `ACTIONS` de `character_animator.gd` y una prueba en `capture.gd`.

- **Movimiento durante los golpes**: cada ataque define su `move_factor` (fracción de la velocidad).
  - En el suelo ~0.3–0.35.
  - En la carrera, mínimo `RUN_MOVE_FACTOR` (0.75), para conservar la inercia sin acelerar.
  - En el aire es 1.0 (se mantiene el control aéreo).
  - En el deslizamiento rige la física del deslizamiento.
- **Impulsos** (`lunge`, `vertical`): se aplican una vez al empezar los cuadros activos. El `lunge` nunca supera `run_speed` + mitad del lunge (sin acelerar de más).
- **Orientación**: al empezar un golpe, el modelo gira hacia el input (si hay input). La hitbox usa esa dirección y queda fija durante el golpe.

## Datos de los ataques

| Ataque | Dur. (s) | Activo (s) | Cancel. (s) | Daño | Alcance / radio / altura (m) | Empuje | Flujo | Sacudida | Hit-stop |
|---|---|---|---|---|---|---|---|---|---|
| punch_right | 0.32 | 0.08–0.16 | 0.18 | 10 | 1.0 / 0.55 / 1.25 | 2 | 6 | 0 | — |
| punch_left | 0.36 | 0.10–0.19 | 0.20 | 14 | 1.0 / 0.6 / 1.25 | 3 | 8 | 0.12 | — |
| kick | 0.50 | 0.17–0.30 | 0.34 | 22 | 1.25 / 0.7 / 1.0 | 6 | 12 | 0.4 | 0.07 |
| critical_strike | 0.55 | 0.20–0.36 | 0.42 | 40 | 1.1 / 0.95 / 1.0 | 9 | — | 0.6 | 0.11 |
| run_punch | 0.40 | 0.10–0.22 | 0.22 | 12 | 1.25 / 0.6 / 1.2 | 4.5 | 8 | 0.15 | — |
| air_punch | 0.35 | 0.09–0.20 | 0.20 | 12 | 1.0 / 0.65 / 0.9 | 3 | 9 | 0.1 | — |
| air_spin_kick | 0.45 | 0.10–0.32 | 0.32 | 20 | 0.6 / 1.0 / 0.9 | 6 | 12 | 0.35 | 0.06 |
| slide_kick | 0.40 | 0.10–0.26 | 0.26 | 16 | 1.0 / 0.75 / 0.35 | 5 | 11 | 0.25 | — |
| rising_uppercut | 0.42 | 0.12–0.24 | 0.26 | 18 | 0.9 / 0.65 / 1.4 | 5 | 12 | 0.3 | 0.05 |
| hook | 0.46 | 0.16–0.27 | 0.30 | 18 | 0.95 / 0.8 / 1.3 | 5 | 10 | 0.25 | 0.04 |
| elbow | 0.36 | 0.10–0.19 | 0.21 | 15 | 0.8 / 0.6 / 1.3 | 3 | 9 | 0.2 | — |
| knee | 0.44 | 0.14–0.25 | 0.28 | 20 | 0.85 / 0.65 / 1.0 | 4 | 12 | 0.35 | 0.06 |
| backfist | 0.42 | 0.15–0.27 | 0.29 | 17 | 0.5 / 1.05 / 1.3 | 5 | 11 | 0.25 | 0.04 |
| roundhouse (remate) | 0.60 | 0.24–0.38 | 0.46 | 30 | 1.2 / 0.9 / 1.3 | 9 | 14 | 0.5 | 0.09 |
| hammer (remate) | 0.62 | 0.30–0.42 | 0.50 | 34 | 1.0 / 0.9 / 0.8 | 7 | 15 | 0.7 | 0.10 |
| sweep | 0.55 | 0.16–0.38 | 0.42 | 16 | 0.2 / 1.35 / 0.35 | 4.5 | 12 | 0.3 | 0.05 |
| shoulder_charge | 0.50 | 0.10–0.34 | 0.36 | 20 | 0.9 / 0.75 / 1.1 | 9 | 12 | 0.45 | 0.07 |
| dive_kick | 0.50 | 0.10–0.46 | 0.46 | 22 | 0.8 / 0.8 / 0.5 | 6 | 13 | 0.4 | 0.06 |

El hit-stop solo se aplica en golpes fuertes del combo (paso 3 en adelante o `ender`) y en el **crítico**.

Enemigos, sus armas y habilidades: [ENEMIES.md](ENEMIES.md). Al derrotar a uno, el jugador festeja (`kk_cheer`) si queda quieto.

## Medidor de flujo (`CombatFlowMeter`)

Mide el ritmo, no es vida.
- **Ganancia por golpe conectado**: `flow` del ataque × (1 + `combo_step_bonus` × (paso − 1)), + `finisher_bonus` si es el remate, + `chain_bonus` × eslabones de cadena (tope: `max_chain_bonus_links`).
- **Decaimiento**: tras `meter_decay_delay` s sin conectar, baja a `meter_decay_rate` por segundo.

| Estado | Rango | Efecto |
|---|---|---|
| LOW | < 40 | Normal |
| FLOW | 40–85 | Daño ×1.15; ataques y animaciones ×1.12 más rápidos |
| CRITICAL | ≥ 85 | Además, **ventana de crítico** |

**Crítico por timing (determinista)**:
- En CRITICAL, cada golpe conectado abre una ventana entre `critical_window_open` (0.15 s) y `critical_window_close` (0.45 s) después del impacto.
- Si el **siguiente ataque empieza** dentro de la ventana, se convierte en `critical_strike`: patada giratoria, daño 40, empuje ×1.4, partículas celestes, hit-stop y sacudida mayores. Luego el medidor baja al umbral de FLOW.
- **No es automático ni aleatorio**: un clic demasiado temprano queda en buffer y sale antes de que abra la ventana, así que es un golpe normal. Esto está verificado por las pruebas 11a y 11b.
- Solo en contextos de suelo.

## Cadena de flujo

Alternar **movimiento** (salto, doble salto, aterrizaje, deslizamiento, esquiva) y **golpes conectados**, con menos de `chain_window` (0.8 s) entre cada evento, suma un eslabón. Si pasa más tiempo, la cadena vuelve a 0. La bonificación usa como máximo `max_chain_bonus_links` (4) eslabones.

Ejemplos que encadenan:
- correr → golpe → salto → golpe aéreo → aterrizaje;
- salto → doble salto → patada giratoria;
- deslizamiento → barrida → salto.

El HUD muestra "CADENA xN" desde 2 eslabones.

## Hitboxes (`AttackHitbox`)

- Es una **consulta de esfera** al espacio físico (`intersect_shape`) solo durante los cuadros activos. No crea nodos, no colisiona con mallas visuales y solo ve áreas de la capa 4 "hurtbox".
- Cada objetivo se golpea **una vez por ataque**: hay un registro por ataque que se limpia al empezar el siguiente.
- La esfera se ubica en `pies + facing × reach + arriba × height` y respeta la dirección. Verificado: de espaldas no conecta.

### Contrato de objetivo (NPC o enemigo futuro)

- Un `Area3D` en la capa `AttackHitbox.HURTBOX_LAYER` (capa 4), hijo de un nodo con `take_hit(hit: Dictionary)`.
- `hit` lleva: `attack`, `damage`, `critical`, `step`, `knockback` (Vector3), `point`, `attacker` y `flow_gain`.
- Referencia: `prop-training-dummy-01` (se balancea como resorte y emite `hit_received`).

## Feedback

| Efecto | Implementación |
|---|---|
| Sacudida de cámara | `player.add_camera_shake(trauma)`: offsets de la cámara con decaimiento en tiempo real. |
| Hit-stop | `Engine.time_scale = hitstop_time_scale` (0.05) durante `hitstop` s reales. Un contador evita que un hit-stop viejo restaure el tiempo antes de uno nuevo, y se restaura siempre en `_exit_tree`. |
| Partículas | Un solo `CPUParticles3D` reutilizado: 14 cubitos (24 en crítico), crema o celeste. |
| Sonido | El proyecto no tiene audio: señal `impact_sound_requested(kind)` (`light`, `heavy`, `critical`) lista para conectar. |
| HUD | Ver abajo. |

## HUD (`CombatHUD`)

Un solo `Control` dibujado a mano, abajo a la izquierda:
- etiqueta "FLOW" y el estado (FLOW / CRÍTICO);
- barra azul de 220 × 9 px que se aclara por estado, con marca del umbral de FLOW y sección crítica delineada;
- con la ventana de crítico abierta, la sección pulsa y aparece "¡YA!";
- texto emergente: "COMBO xN", "CADENA xN" y "¡CRÍTICO!".

## Parámetros (`@export` en PlayerCombatController)

| Grupo | Parámetro | Valor |
|---|---|---|
| Combo | `combo_window` / `input_buffer` / `max_combo` | 0.45 s / 0.3 s / 3 |
| Daño | `damage_scale` / `flow_damage_multiplier` / `flow_speed_multiplier` | 1.0 / 1.15 / 1.12 |
| Medidor | `meter_min` / `meter_max` | 0 / 100 |
| | `flow_threshold` / `critical_threshold` | 40 / 85 |
| | `critical_window_open` / `critical_window_close` | 0.15 / 0.45 s |
| | `meter_decay_delay` / `meter_decay_rate` | 1.6 s / 14 por s |
| | `finisher_bonus` / `chain_bonus` / `chain_window` / `max_chain_bonus_links` | 10 / 4 / 0.8 s / 4 |
| Feedback | `hitstop_time_scale` / `hitstop_scale` / `shake_scale` | 0.05 / 1.0 / 1.0 |

Los tiempos, el daño y los alcances de cada ataque están en `attack_library.gd`.

## Validación

`$GODOT --path . -- --capture=<tag>` corre la prueba de gameplay con el jugador real e inputs simulados. Los ataques se simulan con la tecla J: un `InputEventAction` sintético reinicia las acciones presionadas con `Input.action_press`, lo que es un artefacto de la prueba.

Resultado: **40/40 PASS**.
- Los 14 puntos pedidos.
- Los 6 ataques contextuales por separado.
- La cadena de flujo.
- La dirección del golpe.
- El crítico dentro y fuera de la ventana.
- Los 13 casos de movimiento contextual.

### Golpes fuertes y combos mixtos (2026-12-21)

Pruebas H1–H11 de `capture.gd`: fuerte = `hook`; `HH`, `LH`, `HL`, `LLLL`, `HHHH`, `LLH` dan la secuencia esperada; tras un remate el combo vuelve a empezar; agachado + fuerte = `sweep`; salto + fuerte = `dive_kick` (la velocidad vertical baja más de 2 m/s); correr + fuerte = `shoulder_charge` (más de 8 m/s durante el golpe).
