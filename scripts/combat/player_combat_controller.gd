extends Node
## PlayerCombatController: combate cuerpo a cuerpo del jugador.
##
## - Clic izquierdo (acción "attack") = golpe liviano; Q, L o clic central
##   (acción "heavy") = golpe fuerte. ComboManager decide el paso y
##   AttackLibrary.pick() el golpe según la mezcla de botones.
## - El contexto de movimiento elige la secuencia (AttackLibrary.SEQUENCES):
##   ground, run, air (1 golpe por salto), air_double (1 golpe tras el doble salto).
## - El tiempo del ataque (cuadros activos, cancelación, daño) corre aquí, separado
##   de la animación, que solo se dispara en CharacterAnimator.
## - CombatFlowMeter mide el ritmo; en CRITICAL hay una ventana después de cada
##   impacto: un ataque que empieza dentro de ella es crítico.
## - Cadena de flujo: alternar movimiento (salto, doble salto, aterrizaje) y
##   golpes conectados dentro de `chain_window` suma eslabones y bonifica el medidor.
## - Feedback: sacudida de cámara, hit-stop en el remate/crítico, partículas.
##
## El jugador llama a physics_update() antes de move_and_slide() y consulta
## move_factor(), is_facing_locked() y can_cancel_into_jump().

const AttackLibrary := preload("res://scripts/combat/attack_library.gd")
const ComboManager := preload("res://scripts/combat/combo_manager.gd")
const CombatFlowMeter := preload("res://scripts/combat/combat_flow_meter.gd")
const AttackHitbox := preload("res://scripts/combat/attack_hitbox.gd")

signal attack_started(attack_name: String, step: int, context: String, critical: bool)
signal attack_hit(target: Node, hit: Dictionary)
## Hook de audio: no hay sonidos en el proyecto todavía.
signal impact_sound_requested(kind: String)
signal chain_changed(chain: int)

@export_group("Combo")
@export var combo_window := 0.45
@export var input_buffer := 0.3
@export var max_combo := 4

@export_group("Daño")
@export var damage_scale := 1.0
## Multiplicadores en estado FLOW.
@export var flow_damage_multiplier := 1.15
@export var flow_speed_multiplier := 1.12

@export_group("Medidor de flujo")
@export var meter_min := 0.0
@export var meter_max := 100.0
@export var flow_threshold := 40.0
@export var critical_threshold := 85.0
@export var critical_window_open := 0.15
@export var critical_window_close := 0.45
@export var meter_decay_delay := 1.6
@export var meter_decay_rate := 14.0
@export var finisher_bonus := 10.0
@export var chain_bonus := 4.0
## Tiempo máximo entre eventos alternados (movimiento ↔ golpe) para encadenar.
@export var chain_window := 0.8
## Eslabones máximos que cuentan para la bonificación (evita ganancias infinitas).
@export var max_chain_bonus_links := 4

@export_group("Feedback")
@export var hitstop_time_scale := 0.05
@export var hitstop_scale := 1.0 # multiplica el hit-stop de cada ataque (0 = desactivado)
@export var shake_scale := 1.0

var combo := ComboManager.new()
var meter := CombatFlowMeter.new()
var hitbox := AttackHitbox.new()

## Ataque en curso ({} si no hay).
var current := {}
var current_name := ""
var current_critical := false
var chain := 0

var _player: CharacterBody3D
var _animator: RefCounted
var _attack_time := 0.0
var _speed := 1.0
var _facing := Vector3.FORWARD
var _impulse_done := false
var _air_attacks := 0
var _clock := 0.0
var _last_chain_time := -999.0
var _last_chain_kind := ""
var _hitstop_id := 0
var _particles: CPUParticles3D


func setup(player: CharacterBody3D, animator: RefCounted) -> void:
	_player = player
	_animator = animator
	combo.window = combo_window
	combo.buffer_time = input_buffer
	combo.max_steps = max_combo
	meter.min_value = meter_min
	meter.max_value = meter_max
	meter.value = meter_min
	meter.flow_threshold = flow_threshold
	meter.critical_threshold = critical_threshold
	meter.critical_open = critical_window_open
	meter.critical_close = critical_window_close
	meter.decay_delay = meter_decay_delay
	meter.decay_rate = meter_decay_rate
	meter.finisher_bonus = finisher_bonus
	meter.chain_bonus = chain_bonus
	_build_particles()


## Al cambiar de personaje el animador es otro.
func set_animator(animator: RefCounted) -> void:
	_animator = animator
	current = {}
	current_name = ""
	combo.reset()


## heavy = true: golpe fuerte (acción "heavy").
func press_attack(heavy := false) -> void:
	combo.press("H" if heavy else "L")


func is_attacking() -> bool:
	return not current.is_empty()


func is_facing_locked() -> bool:
	return is_attacking()


## Fracción de la velocidad de movimiento permitida (los golpes no congelan).
func move_factor() -> float:
	if current.is_empty():
		return 1.0
	if combo.context == "run" and not AttackLibrary.is_air(combo.context):
		return maxf(current.move_factor, AttackLibrary.RUN_MOVE_FACTOR)
	return current.move_factor


## Golpes aéreos usados desde el último despegue (el aterrizaje los cuenta).
func air_attacks_this_jump() -> int:
	return _air_attacks


## Una acción de movimiento (esquiva) corta el golpe actual con fundido.
func cancel_for_movement() -> void:
	if is_attacking():
		_cancel_attack()


func can_cancel_into_jump() -> bool:
	return current.is_empty() or _attack_time >= current.cancel


## Segundos hasta que el ataque actual se pueda cancelar (para el buffer de salto).
func time_to_cancel() -> float:
	return 0.0 if can_cancel_into_jump() else (current.cancel - _attack_time) / _speed


func physics_update(delta: float) -> void:
	_clock += delta
	combo.update(delta)
	meter.update(delta)

	if not current.is_empty():
		_attack_time += delta * _speed
		var active: Array = current.active
		if _attack_time >= active[0] and not _impulse_done:
			_apply_impulse()
		if _attack_time >= active[0] and _attack_time <= active[1]:
			_detect_hits()
		if _attack_time >= current.length:
			_end_attack()
		elif _attack_time >= current.cancel and combo.has_buffered():
			_try_start_attack() # encadenar en el punto de cancelación
	elif combo.has_buffered():
		_try_start_attack()


## Eventos del controlador de movimiento: jump, double_jump, land.
func on_movement_event(kind: String) -> void:
	match kind:
		"jump":
			if is_attacking() and not AttackLibrary.is_air(combo.context):
				_cancel_attack() # cancelar un golpe con un salto (después del punto de cancelación)
			_air_attacks = 0
		"double_jump":
			if is_attacking():
				_cancel_attack()
			_air_attacks = 0
		"land":
			if is_attacking() and AttackLibrary.is_air(combo.context):
				_cancel_attack()
			_air_attacks = 0
	_register_chain_event("move")


# --- Ataques ------------------------------------------------------------------

func _context() -> String:
	if not _player.is_on_floor():
		return "air_double" if _player.has_double_jumped() else "air"
	match _player.get_state_name():
		"slide":
			return "slide"
		"crouch":
			return "crouch"
	var hspeed := Vector2(_player.velocity.x, _player.velocity.z).length()
	return "run" if hspeed > (_player.walk_speed + _player.run_speed) * 0.5 else "ground"


func _try_start_attack() -> void:
	var context := _context()
	if AttackLibrary.is_air(context) and _air_attacks >= 1:
		combo.reset() # golpe aéreo ya usado en esta fase del salto
		return
	var step := combo.next_step(context, AttackLibrary.chain_length(context))
	var history := (combo.history if step > 1 else "") + combo.buffered_button()
	var attack_name := AttackLibrary.pick(combo.context if step > 1 else context, step, history)
	var critical := false
	if not AttackLibrary.is_air(context) and meter.critical_window_open():
		attack_name = AttackLibrary.CRITICAL
		critical = true
		meter.consume_critical()
	combo.start(step, context)
	if AttackLibrary.is_air(context):
		_air_attacks += 1
	if context == "crouch":
		_player.stand_up() # el contraataque se incorpora

	current = AttackLibrary.get_attack(attack_name)
	if current.get("ender", false):
		combo.step = combo.max_steps # remate: el próximo golpe abre un combo nuevo
	current_name = attack_name
	current_critical = critical
	_attack_time = 0.0
	_impulse_done = false
	_speed = flow_speed_multiplier if meter.get_state() != CombatFlowMeter.State.LOW else 1.0
	# Golpear hacia donde apunta el input; si no hay input, hacia donde mira.
	var input_dir: Vector3 = _player.get_input_direction()
	if input_dir.length() > 0.1:
		_player.face_direction(input_dir)
	_facing = _player.get_facing()
	hitbox.begin()
	_animator.play_action(current.anim, _speed)
	attack_started.emit(attack_name, step, context, critical)


func _apply_impulse() -> void:
	_impulse_done = true
	if current.lunge > 0.0:
		var v: Vector3 = _player.velocity
		var along := v.dot(_facing)
		# Impulso hacia adelante sin acumular: nunca supera lunge + la velocidad de carrera.
		var boosted := minf(along + current.lunge, _player.run_speed + current.lunge * 0.5)
		v += _facing * maxf(boosted - along, 0.0)
		_player.velocity = v
	if current.vertical != 0.0:
		_player.velocity.y = minf(_player.velocity.y, 0.0) + current.vertical


func _detect_hits() -> void:
	var space := _player.get_world_3d().direct_space_state
	for h in hitbox.query(space, _player.global_position, _facing, current):
		_on_hit(h.target, h.point)


func _on_hit(target: Node, point: Vector3) -> void:
	var flow := meter.get_state() != CombatFlowMeter.State.LOW
	var damage: float = current.damage * damage_scale * (flow_damage_multiplier if flow else 1.0)
	var finisher: bool = combo.step >= 3 or current.get("ender", false)
	_register_chain_event("attack")
	var hit := {
		"attack": current_name,
		"damage": damage,
		"critical": current_critical,
		"step": combo.step,
		"knockback": _facing * current.knockback * (1.4 if current_critical else 1.0),
		"point": point,
		"attacker": _player,
	}
	target.take_hit(hit)
	var gained := meter.register_hit(current.flow, combo.step, finisher, mini(chain, max_chain_bonus_links))
	hit["flow_gain"] = gained
	attack_hit.emit(target, hit)

	# Feedback.
	var strong: bool = finisher or current_critical
	_player.add_camera_shake(current.shake * shake_scale * (1.5 if current_critical else 1.0))
	if current.hitstop > 0.0 and strong:
		_hitstop(current.hitstop * hitstop_scale)
	_burst(point, current_critical)
	impact_sound_requested.emit("critical" if current_critical else ("heavy" if strong else "light"))


func _end_attack() -> void:
	current = {}
	current_name = ""
	current_critical = false
	combo.finish()
	if combo.has_buffered():
		_try_start_attack()


func _cancel_attack() -> void:
	_animator.cancel_action()
	current = {}
	current_name = ""
	current_critical = false
	combo.finish()


# --- Cadena de flujo -----------------------------------------------------------

func _register_chain_event(kind: String) -> void:
	var gap := _clock - _last_chain_time
	if gap > chain_window:
		chain = 0
	elif kind != _last_chain_kind:
		chain += 1
		chain_changed.emit(chain)
	_last_chain_kind = kind
	_last_chain_time = _clock



func chain_active() -> bool:
	return chain > 0 and _clock - _last_chain_time <= chain_window


# --- Feedback ------------------------------------------------------------------

## Congela el juego un instante (tiempo real, no escalado).
func _hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	Engine.time_scale = hitstop_time_scale
	_hitstop_id += 1
	var my_id := _hitstop_id
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _hitstop_id: # un hit-stop más nuevo extiende el congelamiento
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0 # nunca dejar el juego congelado


func _build_particles() -> void:
	_particles = CPUParticles3D.new()
	_particles.top_level = true
	_particles.emitting = false
	_particles.one_shot = true
	_particles.amount = 14
	_particles.lifetime = 0.35
	_particles.explosiveness = 1.0
	_particles.direction = Vector3.UP
	_particles.spread = 75.0
	_particles.initial_velocity_min = 2.0
	_particles.initial_velocity_max = 4.5
	_particles.gravity = Vector3(0, -9.0, 0)
	_particles.scale_amount_min = 0.5
	_particles.scale_amount_max = 1.0
	var quad := BoxMesh.new()
	quad.size = Vector3(0.06, 0.06, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	_particles.mesh = quad
	add_child(_particles)


func _burst(point: Vector3, critical: bool) -> void:
	_particles.global_position = point
	_particles.color = Color(0.55, 0.85, 1.0) if critical else Color(1.0, 0.93, 0.7)
	_particles.amount = 24 if critical else 14
	_particles.restart()
	_particles.emitting = true
