extends CharacterBody3D
## Controlador del jugador (PlayerMovement): movimiento relativo a la cámara,
## cámara en tercera persona con SpringArm3D y máquina de estados de movimiento.
##
## Estados: IDLE, WALK, RUN, CROUCH, SLIDE, JUMP, DOUBLE_JUMP, FALL, LANDING,
## DODGE, RECOVER (ATTACKING es una capa encima: ver PlayerCombatController).
## Las combinaciones NO están programadas como secuencias: cada estado declara
## qué acciones lo pueden interrumpir (INTERRUPTS) y la física conserva el
## impulso entre estados (salto desde carrera o deslizamiento, deslizamiento al
## aterrizar con Ctrl, esquiva que conserva parte de la velocidad, etc.).
##
## Este script es la única fuente de verdad del estado: CharacterAnimator solo
## muestra el clip que se le indica. El mortal del doble salto y la voltereta de
## la esquiva rotan el hueso Hips; este cuerpo nunca rota.

## Personajes jugables (Tab cambia entre ellos). Comparten rig, animaciones y controlador.
const PLAYABLES := [
	preload("res://asset-library/characters/chr-bernardo-01/source/generator.gd"),
	preload("res://asset-library/characters/chr-eloisa-01/source/generator.gd"),
]
const PLAYABLE_NAMES := ["Bernardo", "Eloísa"]
const Locomotion := preload("res://asset-library/animations/anim-humanoid-locomotion-01/source/generator.gd")
const CharacterAnimator := preload("res://scripts/character/character_animator.gd")
const CombatController := preload("res://scripts/combat/player_combat_controller.gd")

enum S { IDLE, WALK, RUN, CROUCH, SLIDE, JUMP, DOUBLE_JUMP, FALL, LANDING, DODGE, RECOVER }
const STATE_NAMES := ["idle", "walk", "run", "crouch", "slide", "jump", "double_jump", "fall",
		"landing", "dodge", "recover"]

## Acciones que pueden interrumpir cada estado. Es la regla que consulta _can();
## de aquí salen todas las combinaciones posibles.
## (move = cambiar libremente entre idle/walk/run; attack lo resuelve el combate
## según su propio punto de cancelación.)
const INTERRUPTS := {
	S.IDLE: ["move", "jump", "attack", "crouch", "dodge"],
	S.WALK: ["move", "jump", "attack", "crouch", "dodge"],
	S.RUN: ["move", "jump", "attack", "slide", "dodge"],
	S.CROUCH: ["jump", "attack", "stand", "dodge", "slide"],
	S.SLIDE: ["jump", "attack", "stand"],
	S.JUMP: ["double_jump", "attack"],
	S.DOUBLE_JUMP: ["attack"],
	S.FALL: ["double_jump", "attack"],
	S.LANDING: ["move", "jump", "attack", "crouch", "slide", "dodge"],
	S.DODGE: ["jump", "attack", "slide"], # después de dodge_cancel_time
	S.RECOVER: ["move", "jump", "attack", "crouch", "slide", "dodge"],
}

@export_group("Suelo")
@export var walk_speed := 4.0
@export var run_speed := 8.0
@export var crouch_speed := 2.0
@export var acceleration := 30.0
## Margen anti-parpadeo entre walk y run (m/s).
@export var run_hysteresis := 0.4

@export_group("Salto")
@export var jump_velocity := 5.0
@export var double_jump_velocity := 6.0
## Multiplica la velocidad horizontal al hacer el doble salto (impulso aéreo).
@export var double_jump_momentum := 1.15
## Margen (s) para saltar después de dejar el suelo.
@export var coyote_time := 0.1
## Margen (s) en que un salto presionado antes de poder saltar se recuerda.
@export var jump_buffer_time := 0.12
## En el aire se conserva la velocidad que se traía (no frena a walk_speed).
@export var air_acceleration := 14.0
@export var air_drag := 1.5

@export_group("Deslizamiento")
## Velocidad mínima para que Ctrl inicie un deslizamiento en vez de agacharse.
@export var slide_min_speed := 5.5
@export var slide_boost := 1.1
@export var slide_max_speed := 12.0
## Desaceleración por fricción (m/s²); en pendiente la gravedad la compensa o la supera.
@export var slide_friction := 6.0
@export var slide_end_speed := 2.2
## Giro máximo durante el deslizamiento (rad/s).
@export var slide_steer := 1.6

@export_group("Esquiva")
@export var dodge_speed := 9.0
## Fracción de la velocidad previa que se conserva al esquivar.
@export var dodge_keep := 0.35
@export var dodge_time := 0.4
## Desde aquí la esquiva acepta otras acciones (salto, ataque, deslizamiento).
@export var dodge_cancel_time := 0.22
@export var dodge_cooldown := 0.5

@export_group("Aterrizaje")
## Velocidad vertical de impacto (m/s) para aterrizaje medio y pesado.
@export var landing_medium_speed := 5.0
@export var landing_heavy_speed := 9.0
@export var recover_time := 0.15

@export_group("Vida")
@export var max_health := 100.0
## Invulnerabilidad tras recibir un golpe (s).
@export var hurt_invulnerability := 0.6
@export var respawn_point := Vector3(0, 0.1, 26)

@export_group("Cámara")
@export var mouse_sensitivity := 0.004
@export var key_turn_speed := 2.2

## jump, double_jump, land, slide, dodge: eventos de movimiento (cadena de flujo del combate).
signal movement_event(kind: String)
signal state_changed(from: String, to: String)
signal health_changed(health: float, max_health: float)
signal character_changed(character_name: String)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var state := S.IDLE
var _state_time := 0.0
var _landing_clip := "landing"
var _landing_time := 0.0
var _landing_factor := 1.0

var _model: Node3D
var _body_shape: CapsuleShape3D
var _body_col: CollisionShape3D
var _animator: CharacterAnimator
var _combat: CombatController
var _cam_pivot: Node3D
var _spring: SpringArm3D
var _camera: Camera3D
var _trauma := 0.0

var _input_dir := Vector3.ZERO
var _can_double_jump := true
var _coyote := 0.0
var _jump_buffer := 0.0
var _dodge_buffer := 0.0
var _dodge_cd := 0.0
var _was_on_floor := true
var _air_vy := 0.0 # velocidad vertical justo antes de tocar suelo
var _used_double_jump := false
var _lean := Vector2.ZERO
var _prev_h := Vector3.ZERO

var health := 100.0
var _invulnerable := 0.0
var _driving := false
var _saved_layers := Vector2i(1, 1)
## Personaje inicial: índice de PLAYABLES; se elige con -- --character=N.
var _char_index := _initial_character()
var _turn_cd := 0.0
var _cheer_in := 0.0
## Festejos hechos (para las pruebas).
var cheers := 0
## Medias vueltas hechas (para las pruebas).
var turns := 0

var _yaw := 0.0
var _pitch := -0.22


func _ready() -> void:
	_body_col = CollisionShape3D.new()
	_body_shape = CapsuleShape3D.new()
	_body_shape.radius = 0.35
	_body_col.shape = _body_shape
	add_child(_body_col)
	_set_body_height(1.8)
	floor_snap_length = 0.3
	# Las veredas y plataformas son láminas de colisión a 0.14–0.145 m: contra el
	# borde, la cápsula (r = 0.35) toca con una normal a ~54° de la vertical, y con
	# los 45° por defecto eso cuenta como pared y el personaje queda trabado.
	floor_max_angle = deg_to_rad(60.0)
	_build_model()
	_build_camera()
	_combat = CombatController.new()
	_combat.name = "Combat"
	add_child(_combat)
	_combat.setup(self, _animator)
	_combat.attack_hit.connect(_on_attack_hit)
	movement_event.connect(_combat.on_movement_event)


static func _initial_character() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--character="):
			return clampi(int(a.get_slice("=", 1)), 0, PLAYABLES.size() - 1)
	return 0


func _build_model() -> void:
	health = max_health
	_model = PLAYABLES[_char_index].build()
	add_child(_model)
	_model.rotation.y = PI # arranca mirando hacia la iglesia (-Z)
	_animator = CharacterAnimator.new(_model)


## Cambia al siguiente personaje jugable conservando posición, orientación y estado.
func switch_character() -> void:
	var facing_y := _model.rotation.y
	remove_child(_model)
	_model.queue_free()
	_char_index = (_char_index + 1) % PLAYABLES.size()
	_model = PLAYABLES[_char_index].build()
	add_child(_model)
	_model.rotation.y = facing_y
	_animator = CharacterAnimator.new(_model)
	_combat.set_animator(_animator)
	character_changed.emit(PLAYABLE_NAMES[_char_index])


func get_character_name() -> String:
	return PLAYABLE_NAMES[_char_index]


func _build_camera() -> void:
	_cam_pivot = Node3D.new()
	_cam_pivot.top_level = true
	add_child(_cam_pivot)
	_cam_pivot.global_position = global_position + Vector3(0, 1.6, 0)

	_spring = SpringArm3D.new()
	_spring.spring_length = 6.0
	_spring.margin = 0.2
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	_spring.shape = probe
	_spring.add_excluded_object(get_rid())
	_cam_pivot.add_child(_spring)

	_camera = Camera3D.new()
	_camera.fov = 60.0
	_spring.add_child(_camera)
	_camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if _driving:
		# Conduciendo: solo Esc y la captura del mouse; el resto lo maneja el vehículo.
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				# El primer clic solo captura el mouse; los siguientes actúan.
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					get_viewport().set_input_as_handled()
					return
			MOUSE_BUTTON_WHEEL_UP:
				_spring.spring_length = max(_spring.spring_length - 0.5, 2.5)
			MOUSE_BUTTON_WHEEL_DOWN:
				_spring.spring_length = min(_spring.spring_length + 0.5, 16.0)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch = clamp(_pitch - event.relative.y * mouse_sensitivity, -1.2, 0.35)
	if event.is_action_pressed("switch_character") and not event.is_echo():
		switch_character()
	elif event.is_action_pressed("attack"):
		_combat.press_attack()
	elif event.is_action_pressed("heavy"):
		_combat.press_attack(true)
	elif event.is_action_pressed("dodge"):
		_dodge_buffer = 0.15


# --- Bucle de física ------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	_state_time += delta
	_dodge_cd -= delta
	_invulnerable -= delta
	_dodge_buffer -= delta
	_jump_buffer -= delta
	_yaw += Input.get_axis("cam_right", "cam_left") * key_turn_speed * delta

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	_input_dir = Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y)
	var crouch_held := Input.is_action_pressed("crouch")
	if Input.is_action_just_pressed("jump"):
		# Durante un golpe el salto espera al punto de cancelación (buffer).
		_jump_buffer = maxf(jump_buffer_time, _combat.time_to_cancel() + 0.05)

	# Contacto con el suelo.
	if on_floor:
		_coyote = coyote_time
		_can_double_jump = true
		if not _was_on_floor:
			_on_landed(crouch_held)
	else:
		_coyote -= delta
		_air_vy = velocity.y
		velocity.y -= gravity * delta
		if _is_grounded_state() and _coyote <= 0.0:
			_set_state(S.FALL) # se salió de un borde caminando, corriendo o deslizándose
	_was_on_floor = on_floor

	_handle_actions(on_floor, crouch_held)
	_apply_movement(delta, crouch_held)
	_update_lean(delta, on_floor)

	_combat.physics_update(delta)
	move_and_slide()
	_update_animation()


## Acciones discretas: salto, doble salto, esquiva, agacharse/deslizarse, pararse.
func _handle_actions(on_floor: bool, crouch_held: bool) -> void:
	var hspeed := _hspeed()
	var cancel_ok := _combat.can_cancel_into_jump()
	if _jump_buffer > 0.0 and cancel_ok:
		if _coyote > 0.0 and _can("jump"):
			_jump()
			return
		if not on_floor and _can_double_jump and _can("double_jump"):
			_double_jump()
			return
	if _dodge_buffer > 0.0 and on_floor and _dodge_cd <= 0.0 and cancel_ok and _can("dodge"):
		_dodge()
		return
	if not on_floor:
		return
	if crouch_held:
		if state != S.SLIDE and hspeed >= slide_min_speed and _can("slide"):
			_start_slide()
		elif state != S.SLIDE and state != S.CROUCH and hspeed < slide_min_speed and _can("crouch"):
			_set_state(S.CROUCH)
	elif state == S.CROUCH:
		_set_state(S.IDLE) # pararse: idle/walk/run se ajustan por velocidad abajo


## Velocidad y dirección según el estado (conservando el impulso).
func _apply_movement(delta: float, crouch_held: bool) -> void:
	var h := Vector3(velocity.x, 0, velocity.z)
	var dir := _input_dir
	var running := Input.is_action_pressed("run")
	match state:
		S.SLIDE:
			h = _slide_velocity(h, delta)
			if h.length() < slide_end_speed or (not crouch_held and _state_time > 0.25):
				_end_slide(crouch_held)
		S.DODGE:
			if _state_time >= dodge_time:
				if crouch_held and h.length() >= slide_min_speed:
					_start_slide() # esquivar → deslizarse
				else:
					_set_state(S.RECOVER)
					_landing_factor = 0.75
			elif _state_time > dodge_time * 0.6:
				h = h.move_toward(Vector3.ZERO, 10.0 * delta) # pierde impulso al final
		S.JUMP, S.DOUBLE_JUMP, S.FALL:
			# En el aire se conserva el impulso: el input orienta, no frena.
			if dir.length() > 0.05:
				var target_speed := maxf(run_speed if running else walk_speed, h.length())
				h = h.move_toward(dir * target_speed * _combat.move_factor(), air_acceleration * delta)
			else:
				h = h.move_toward(Vector3.ZERO, air_drag * delta)
			if state == S.JUMP and velocity.y <= 0.0:
				_set_state(S.FALL)
			elif state == S.DOUBLE_JUMP and _state_time >= _animator.clip_length("double_jump_flip"):
				_set_state(S.FALL)
		_:
			var speed := walk_speed
			if state == S.CROUCH:
				speed = crouch_speed
			elif running:
				speed = run_speed
			if state == S.LANDING or state == S.RECOVER:
				speed *= _landing_factor
			speed *= _combat.move_factor() # los golpes frenan, no congelan
			# Festejo: un momento después de derrotar a un enemigo, si quedó quieto.
			if _cheer_in > 0.0:
				_cheer_in -= delta
				if _cheer_in <= 0.0 and state == S.IDLE and not _combat.is_attacking():
					cheers += 1
					_animator.play_action("kk_cheer", 1.2)
			# Media vuelta: corriendo y con el input contra la marcha, el cuerpo
			# gira con un gesto (el clip es visual; la física ya frena y vuelve).
			_turn_cd -= delta
			if state == S.RUN and _turn_cd <= 0.0 and h.length() > walk_speed and dir.length() > 0.5 \
					and dir.normalized().dot(h.normalized()) < -0.6 and not _combat.is_attacking():
				_turn_cd = 0.8
				turns += 1
				_animator.play_action("turn_180", 1.2)
			h = h.move_toward(dir * speed, acceleration * delta)
			if state == S.LANDING and _state_time >= _landing_time:
				if _landing_factor < 0.9:
					_set_state(S.RECOVER)
				else:
					_set_state(_ground_state_for(h.length()))
			elif state == S.RECOVER and _state_time >= recover_time:
				_set_state(_ground_state_for(h.length()))
			elif state in [S.IDLE, S.WALK, S.RUN]:
				_set_state(_ground_state_for(h.length()))
	velocity.x = h.x
	velocity.z = h.z

	# Orientación: hacia el movimiento (o el deslizamiento), salvo golpes y esquivas.
	var face := dir if state != S.SLIDE else h
	if face.length() > 0.05 and not _combat.is_facing_locked() and state != S.DODGE:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(face.x, face.z), 1.0 - exp(-12.0 * delta))


func _ground_state_for(speed: float) -> S:
	if speed < 0.35:
		return S.IDLE
	var threshold := (walk_speed + run_speed) * 0.5 + (-run_hysteresis if state == S.RUN else run_hysteresis)
	return S.RUN if speed > threshold else S.WALK


# --- Acciones -------------------------------------------------------------------

func _jump() -> void:
	# Saltar conserva la velocidad horizontal (carrera, deslizamiento, esquiva).
	velocity.y = jump_velocity
	_coyote = 0.0
	_jump_buffer = 0.0
	_set_state(S.JUMP)
	movement_event.emit("jump")


## Segundo impulso en el aire: mortal visual y algo más de impulso horizontal.
## No se puede volver a saltar hasta tocar el suelo.
func _double_jump() -> void:
	velocity.y = double_jump_velocity
	var h := Vector3(velocity.x, 0, velocity.z) * double_jump_momentum
	h = h.limit_length(run_speed * 1.2)
	velocity.x = h.x
	velocity.z = h.z
	_can_double_jump = false
	_jump_buffer = 0.0
	_set_state(S.DOUBLE_JUMP)
	movement_event.emit("double_jump")


## Esquiva: ráfaga en la dirección del input (o al frente) que conserva parte
## de la velocidad previa. Cancela un golpe ya pasado su punto de cancelación.
func _dodge() -> void:
	var dir := _input_dir.normalized() if _input_dir.length() > 0.1 else get_facing()
	var h := dir * dodge_speed + Vector3(velocity.x, 0, velocity.z) * dodge_keep
	h = h.limit_length(dodge_speed * 1.2)
	velocity.x = h.x
	velocity.z = h.z
	face_direction(dir)
	_combat.cancel_for_movement()
	_dodge_buffer = 0.0
	_dodge_cd = dodge_cooldown
	_set_state(S.DODGE)
	movement_event.emit("dodge")


func _start_slide() -> void:
	var h := Vector3(velocity.x, 0, velocity.z)
	if h.length() < 0.1:
		h = get_facing() * slide_min_speed
	h = (h * slide_boost).limit_length(slide_max_speed)
	velocity.x = h.x
	velocity.z = h.z
	_set_state(S.SLIDE)
	movement_event.emit("slide")


## Fricción, pendiente y giro suave durante el deslizamiento.
func _slide_velocity(h: Vector3, delta: float) -> Vector3:
	var n := get_floor_normal() if is_on_floor() else Vector3.UP
	var downhill := (Vector3.DOWN - n * n.dot(Vector3.DOWN)) * gravity # gravedad a lo largo de la pendiente
	h += Vector3(downhill.x, 0, downhill.z) * delta
	var speed := maxf(h.length() - slide_friction * delta, 0.0)
	var d := h.normalized() if h.length() > 0.01 else get_facing()
	if _input_dir.length() > 0.1:
		var angle := d.signed_angle_to(_input_dir.normalized(), Vector3.UP)
		d = d.rotated(Vector3.UP, clampf(angle, -slide_steer * delta, slide_steer * delta))
	return d * minf(speed, slide_max_speed)


func _end_slide(crouch_held: bool) -> void:
	# Al terminar: seguir agachado, incorporarse corriendo o recuperar.
	if crouch_held:
		_set_state(S.CROUCH)
	elif _hspeed() > walk_speed and Input.is_action_pressed("run"):
		_set_state(S.RUN)
	else:
		_landing_factor = 0.7
		_set_state(S.RECOVER)


## Aterrizaje contextual según impacto, velocidad, acción previa y Ctrl.
func _on_landed(crouch_held: bool) -> void:
	var impact := -_air_vy
	var hspeed := _hspeed()
	var from := state
	var air_attack: bool = _combat.air_attacks_this_jump() > 0
	movement_event.emit("land")
	if from not in [S.JUMP, S.DOUBLE_JUMP, S.FALL]:
		_used_double_jump = false
		return # contacto de un cuadro (escalón, borde) sin estar en el aire
	if crouch_held and hspeed >= slide_min_speed:
		_start_slide() # correr → saltar → deslizarse al aterrizar
	elif crouch_held:
		_set_state(S.CROUCH) # aterrizar agachado (listo para contraatacar)
	elif _used_double_jump and not air_attack and impact < landing_heavy_speed:
		# Después del doble salto: rodar si viene rápido, si no aterrizaje medio.
		if hspeed > 4.5:
			_land("dodge_roll", 0.32, 1.0) # rueda hacia adelante y sigue corriendo
		else:
			_land("landing", 0.22, 0.6)
	elif air_attack or impact >= landing_heavy_speed:
		_land("landing_heavy", 0.36, 0.3)
	elif impact >= landing_medium_speed and hspeed < walk_speed + 1.0:
		_land("landing", 0.22, 0.6)
	else:
		_land("landing_light", 0.12, 1.0) # no frena: aterrizar corriendo
	_used_double_jump = false


func _land(clip: String, duration: float, speed_factor: float) -> void:
	_landing_clip = clip
	_landing_time = duration
	_landing_factor = speed_factor
	_set_state(S.LANDING)


# --- Reglas y estado ------------------------------------------------------------

func _can(action: String) -> bool:
	if state == S.DODGE and _state_time < dodge_cancel_time:
		return false
	return action in INTERRUPTS[state]


func _is_grounded_state() -> bool:
	return state in [S.IDLE, S.WALK, S.RUN, S.CROUCH, S.SLIDE, S.LANDING, S.RECOVER, S.DODGE]


func _set_state(next: S) -> void:
	if next == state:
		return
	var prev := state
	state = next
	_state_time = 0.0
	if next == S.DOUBLE_JUMP:
		_used_double_jump = true
	_set_body_height(1.1 if next in [S.CROUCH, S.SLIDE, S.DODGE] else 1.8)
	state_changed.emit(STATE_NAMES[prev], STATE_NAMES[next])


func _set_body_height(h: float) -> void:
	if is_equal_approx(_body_shape.height, h):
		return
	_body_shape.height = h
	_body_col.position.y = h * 0.5


func _hspeed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Inclinación del cuerpo al acelerar y al girar (solo visual, en el modelo).
func _update_lean(delta: float, on_floor: bool) -> void:
	var h := Vector3(velocity.x, 0, velocity.z)
	var accel := (h - _prev_h) / maxf(delta, 0.0001)
	_prev_h = h
	var target := Vector2.ZERO
	if on_floor and state in [S.WALK, S.RUN]:
		var facing := get_facing()
		var right := facing.cross(Vector3.UP)
		target.x = clampf(accel.dot(facing) * 0.6, -8.0, 10.0) # adelante al acelerar
		target.y = clampf(-accel.dot(right) * 0.5, -10.0, 10.0) # hacia la curva
	_lean = _lean.lerp(target, 1.0 - exp(-8.0 * delta))
	_model.rotation.x = deg_to_rad(_lean.x)
	_model.rotation.z = deg_to_rad(_lean.y)


func _update_animation() -> void:
	var hspeed := _hspeed()
	var clip := "idle"
	var scale := 1.0
	match state:
		S.IDLE:
			clip = "idle"
		S.WALK:
			clip = "walk"
			scale = clampf(hspeed / Locomotion.WALK_NATIVE_SPEED, 0.5, 1.6)
		S.RUN:
			clip = "run"
			scale = clampf(hspeed / Locomotion.RUN_NATIVE_SPEED, 0.7, 1.4)
		S.CROUCH:
			clip = "crouch_walk" if hspeed > 0.3 else "crouch_idle"
			scale = clampf(hspeed / Locomotion.CROUCH_NATIVE_SPEED, 0.6, 1.5) if hspeed > 0.3 else 1.0
		S.SLIDE:
			clip = "slide"
		S.JUMP:
			clip = "jump"
		S.DOUBLE_JUMP:
			clip = "double_jump_flip"
		S.FALL:
			clip = "fall"
		S.LANDING:
			clip = _landing_clip
		S.DODGE:
			clip = "dodge_roll"
		S.RECOVER:
			# Mantiene la postura del aterrizaje/deslizamiento mientras se recupera.
			clip = _animator.state if _animator.state in ["landing", "landing_heavy", "slide"] \
					else ("walk" if hspeed > 0.35 else "idle")
			if clip == "slide":
				clip = "crouch_idle"
	_animator.set_locomotion(clip, scale)


# --- API para combate, HUD y pruebas -----------------------------------------------

func get_combat() -> CombatController:
	return _combat


func get_state_name() -> String:
	return STATE_NAMES[state]


func has_double_jumped() -> bool:
	return not _can_double_jump and not is_on_floor()


## Dirección de movimiento pedida por el input (mundo, sin normalizar).
func get_input_direction() -> Vector3:
	return _input_dir


## Hacia dónde mira el modelo (+Z del modelo en el mundo).
func get_facing() -> Vector3:
	return Basis(Vector3.UP, _model.rotation.y) * Vector3.BACK


func face_direction(dir: Vector3) -> void:
	_model.rotation.y = atan2(dir.x, dir.z)


## Pararse al contraatacar desde agachado (lo pide el combate).
func stand_up() -> void:
	if state == S.CROUCH:
		_set_state(S.IDLE)


## Foto del estado de movimiento: velocidad, dirección, impulso, altura, suelo,
## acción y qué acciones lo interrumpen.
func get_movement_snapshot() -> Dictionary:
	return {
		"state": STATE_NAMES[state],
		"time_in_state": _state_time,
		"velocity": velocity,
		"speed": _hspeed(),
		"direction": Vector3(velocity.x, 0, velocity.z).normalized(),
		"vertical_speed": velocity.y,
		"height": global_position.y,
		"on_floor": is_on_floor(),
		"action": _combat.current_name,
		"interrupted_by": INTERRUPTS[state],
		"can_double_jump": _can_double_jump,
	}


# --- Vehículos ---------------------------------------------------------------------

func can_interact() -> bool:
	return not _driving and is_on_floor() and not _combat.is_attacking() \
			and state in [S.IDLE, S.WALK, S.RUN, S.CROUCH, S.LANDING, S.RECOVER]


func is_driving() -> bool:
	return _driving


## Lo llama VehicleInteraction al empezar a subir: apaga el control a pie y la
## colisión; desde aquí la posición la dicta la interacción (puerta → asiento).
func begin_vehicle() -> void:
	_driving = true
	set_physics_process(false)
	_saved_layers = Vector2i(collision_layer, collision_mask)
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	_combat.cancel_for_movement()
	_jump_buffer = 0.0
	_dodge_buffer = 0.0
	_model.rotation = Vector3.ZERO # la orientación la da el transform del cuerpo


## Si el golpe derrotó al objetivo, festeja un momento después.
func _on_attack_hit(target: Node, _hit: Dictionary) -> void:
	if target.has_method("is_dead") and target.is_dead():
		_cheer_in = 0.7


## Cierra los ojos un instante (golpe recibido), si el modelo pestañea.
func _squint(seconds: float) -> void:
	var blink := _model.find_child("Blink", true, false)
	if blink:
		blink.squint(seconds)


func set_clip(clip: String) -> void:
	_animator.set_locomotion(clip, 1.0)


## Gesto de un disparo encima de la locomoción (p. ej. "interact" al abrir una puerta).
func play_gesture(clip: String, speed := 1.0) -> void:
	_animator.play_action(clip, speed)


## Al terminar de bajar: recupera control, colisión, cámara y orientación.
func end_vehicle(pos: Vector3, facing: Vector3) -> void:
	rotation = Vector3.ZERO
	global_position = pos
	velocity = Vector3.ZERO
	collision_layer = _saved_layers.x
	collision_mask = _saved_layers.y
	var yaw := atan2(facing.x, facing.z)
	_model.rotation = Vector3(0, yaw, 0)
	_yaw = yaw + PI
	_cam_pivot.global_position = pos + Vector3(0, 1.6, 0)
	_camera.make_current()
	_set_state(S.IDLE)
	_was_on_floor = true
	_driving = false
	set_physics_process(true)


# --- Vida -------------------------------------------------------------------------

func is_alive() -> bool:
	return health > 0.0


## Objetivo válido para los mobs (no mientras conduce).
func is_targetable() -> bool:
	return is_alive() and not _driving


## Daño de mobs: {damage, knockback, attacker}. Reacción, empuje e invulnerabilidad breve.
func take_damage(hit: Dictionary) -> void:
	if _invulnerable > 0.0 or not is_alive() or state == S.DODGE:
		return # la voltereta esquiva
	health = maxf(health - hit.damage, 0.0)
	_invulnerable = hurt_invulnerability
	velocity += hit.knockback
	_combat.cancel_for_movement()
	_animator.play_action("hit_reaction")
	_squint(0.35)
	add_camera_shake(0.35)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		_respawn.call_deferred()


func _respawn() -> void:
	global_position = respawn_point
	velocity = Vector3.ZERO
	health = max_health
	_invulnerable = 2.0
	_set_state(S.IDLE)
	health_changed.emit(health, max_health)


## Sacudida de cámara (trauma 0..1, decae solo). Usa tiempo real: funciona
## también durante el hit-stop.
func add_camera_shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _process(delta: float) -> void:
	var target := global_position + Vector3(0, 1.6, 0)
	_cam_pivot.global_position = _cam_pivot.global_position.lerp(target, 1.0 - exp(-14.0 * delta))
	_cam_pivot.rotation = Vector3(_pitch, _yaw, 0)
	if _trauma > 0.0:
		_trauma = maxf(_trauma - delta / maxf(Engine.time_scale, 0.01) * 2.2, 0.0)
		var t := Time.get_ticks_msec() / 1000.0
		var amp := _trauma * _trauma * 0.25
		_camera.h_offset = amp * sin(t * 37.0)
		_camera.v_offset = amp * sin(t * 29.0 + 1.3)
