extends RigidBody3D
## VehicleController: un vehículo conducible. Reúne configuración, física,
## transmisión, efectos y audio. Lee el input solo cuando tiene conductor; sin
## conductor queda frenado con freno de mano.
##
## Controles (acciones existentes): move_forward acelera, move_back frena y luego
## pone reversa, move_left/right gira, jump = freno de mano, run = turbo.

const Physics := preload("res://scripts/vehicles/vehicle_physics.gd")
const Transmission := preload("res://scripts/vehicles/vehicle_transmission.gd")
const Effects := preload("res://scripts/vehicles/vehicle_effects.gd")
const Audio := preload("res://scripts/vehicles/vehicle_audio.gd")
const VK := preload("res://scripts/kit/vehicle_kit.gd")
const Catalog := preload("res://scripts/kit/vehicle_catalog.gd")

## Golpe fuerte contra algo (m/s de velocidad perdida en un cuadro).
signal impact(strength: float)

@export var config: Resource

var physics: Physics
var transmission: Transmission
var effects: Effects
var audio: Audio
var model: Node3D
var driver: Node3D = null
## Colisión del remolque (solo buses articulados) y su rótula, en coordenadas del cuerpo.
var trailer_shape: CollisionShape3D
var trailer_joint := Vector3.ZERO
var _trailer_rest := Vector3.ZERO

# Estado de mando (lo leen HUD, efectos y audio).
var throttle := 0.0
var brake := 0.0
var handbrake := true
var turbo_active := false
var turbo_charge := 0.0

## Control opcional de tráfico IA (solo activo cuando driver == null).
var ai_enabled := false
var ai_throttle := 0.0
var ai_brake := 0.0
var ai_steer := 0.0
var ai_handbrake := false
var ai_reverse := false

var _prev_velocity := Vector3.ZERO
var _flipped_time := 0.0


func _ready() -> void:
	mass = config.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, config.center_of_mass_y, 0)
	angular_damp = 0.6
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.35
	pm.bounce = 0.05
	physics_material_override = pm
	add_to_group("vehicles")

	# El modelo y las colisiones salen de la misma ficha del catálogo.
	var spec := Catalog.spec(config.model_key, config.model_params)
	model = VK.build(spec)
	model.position.y = -(config.wheel_drop + config.wheel_radius)
	add_child(model)
	for box in VK.collision_boxes(spec):
		var cs := _box_shape(box[0], box[1] + Vector3(0, model.position.y, 0))
		if box.size() > 2:
			# Remolque del articulado: la caja gira con él alrededor de la rótula.
			trailer_shape = cs
			trailer_joint = Vector3(0, cs.position.y, box[2])
			_trailer_rest = cs.position

	turbo_charge = config.turbo_capacity
	physics = Physics.new(config)
	transmission = Transmission.new(config)
	effects = Effects.new()
	add_child(effects)
	effects.setup(self)
	audio = Audio.new()
	add_child(audio)
	audio.setup(self)


## Gira el remolque (modelo y colisión) `angle` rad respecto del cuerpo delantero.
func set_trailer_angle(angle: float) -> void:
	if trailer_shape == null:
		return
	var b := Basis(Vector3.UP, angle)
	trailer_shape.transform = Transform3D(b, trailer_joint + b * (_trailer_rest - trailer_joint))


func _box_shape(size: Vector3, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	add_child(cs)
	return cs


func _physics_process(delta: float) -> void:
	var fwd := global_transform.basis.z
	var fwd_speed := linear_velocity.dot(fwd)
	var steer_in := 0.0
	var reverse := false
	throttle = 0.0
	brake = 0.0
	turbo_active = false
	if driver:
		var accel := Input.get_action_strength("move_forward")
		var back := Input.get_action_strength("move_back")
		steer_in = Input.get_axis("move_right", "move_left")
		handbrake = Input.is_action_pressed("jump")
		if back > 0.0:
			if fwd_speed > 1.0:
				brake = back # frenar antes de poner reversa
			else:
				throttle = back
				reverse = true
		if accel > 0.0:
			if fwd_speed < -1.0:
				brake = maxf(brake, accel) # frenar la reversa antes de avanzar
			else:
				throttle = accel
				reverse = false
		turbo_active = Input.is_action_pressed("run") and throttle > 0.0 and not reverse and turbo_charge > 0.0
	elif ai_enabled:
		throttle = ai_throttle
		brake = ai_brake
		steer_in = ai_steer
		handbrake = ai_handbrake
		reverse = ai_reverse
	else:
		handbrake = true
		brake = 1.0

	if turbo_active:
		turbo_charge = maxf(turbo_charge - delta, 0.0)
	else:
		turbo_charge = minf(turbo_charge + config.turbo_regen * delta, config.turbo_capacity)

	var drive := transmission.update(delta, fwd_speed, throttle, reverse)
	if turbo_active:
		drive *= config.turbo_multiplier
	physics.integrate(self, delta, {"drive": drive, "brake": brake, "handbrake": handbrake, "steer": steer_in})
	if driver and Engine.get_physics_frames() % 30 == 0 and OS.get_cmdline_user_args().has("--telemetry"):
		var loads := physics.wheels.map(func(w): return "%s:%d%s" % [w.name, int(w.load), "" if w.contact else "*"])
		print("TEL %.0f km/h g=%s rpm=%.0f drive=%.0f thr=%.1f brk=%.1f hb=%s pitch=%.2f %s" % [speed_kmh(), transmission.gear_label(), transmission.rpm, drive, throttle, brake, handbrake, global_transform.basis.z.y, " ".join(loads)])

	# Choques: velocidad perdida de golpe.
	var lost := (_prev_velocity - linear_velocity).length()
	if lost > 3.5 and get_contact_count() > 0:
		impact.emit(lost)
	_prev_velocity = linear_velocity

	_recover_if_flipped(delta)
	effects.update(delta)


## Si queda volcado y casi detenido, se endereza (jugabilidad antes que realismo).
func _recover_if_flipped(delta: float) -> void:
	if global_transform.basis.y.dot(Vector3.UP) < 0.35 and linear_velocity.length() < 2.0:
		_flipped_time += delta
		if _flipped_time > 1.5:
			var yaw := atan2(global_transform.basis.z.x, global_transform.basis.z.z)
			global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 1.2)
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			_flipped_time = 0.0
	else:
		_flipped_time = 0.0


# --- Lectura para HUD, cámara, efectos y pruebas ------------------------------------

func forward_speed() -> float:
	return linear_velocity.dot(global_transform.basis.z)


## Velocidad física real en km/h (lo que muestra el velocímetro).
func speed_kmh() -> float:
	return absf(forward_speed()) * 3.6


func display_name() -> String:
	return config.display_name


func max_speed_kmh() -> float:
	return config.max_speed_kmh


func turbo_ratio() -> float:
	return turbo_charge / config.turbo_capacity


func door_global() -> Vector3:
	return to_global(config.door)


## Transformación donde van los pies del conductor (mirando hacia adelante).
func seat_global() -> Transform3D:
	return Transform3D(global_transform.basis, to_global(config.seat))


func set_driver(node: Node3D) -> void:
	driver = node
	if driver != null:
		ai_enabled = false
	# Un vehículo estacionado se duerme (física en reposo) y dormido ignora las
	# fuerzas del motor: con conductor no se duerme, y al subir se despierta.
	can_sleep = driver == null
	sleeping = false
	if driver:
		audio.start_engine()
	else:
		audio.stop_engine()
