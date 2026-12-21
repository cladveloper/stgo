extends Node3D
## VehicleInteraction: detectar vehículos cercanos, mostrar «E · Conducir», y
## subir y bajar con transiciones animadas. Máquina de estados con tiempos fijos
## (sin callbacks sueltos): ON_FOOT → ENTERING → DRIVING → EXITING → ON_FOOT.
## Mientras conduce, el controlador a pie está desactivado y el personaje queda
## sentado en el asiento del conductor.

const VehicleCamera := preload("res://scripts/vehicles/vehicle_camera.gd")

enum Mode { ON_FOOT, ENTERING, DRIVING, EXITING }

## Distancia a la puerta del conductor para poder subir.
@export var enter_range := 2.4
## Velocidad máxima para poder bajar.
@export var exit_max_kmh := 22.0
@export var walk_to_door_time := 0.35
@export var sit_time := 0.45
@export var exit_time := 0.45

var player: CharacterBody3D
var hud: Control
var mode := Mode.ON_FOOT
var vehicle: RigidBody3D = null

var _prompt: Label3D
var _cameras := {}
var _t := 0.0
var _from := Transform3D()
var _door := Transform3D()
var _exit_to := Transform3D()


func setup(p: CharacterBody3D, h: Control) -> void:
	player = p
	hud = h
	_prompt = Label3D.new()
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.no_depth_test = true
	_prompt.fixed_size = true
	_prompt.pixel_size = 0.0012
	_prompt.font_size = 30
	_prompt.outline_size = 10
	_prompt.modulate = Color(1, 1, 1, 0.95)
	_prompt.outline_modulate = Color(0, 0, 0, 0.7)
	_prompt.visible = false
	add_child(_prompt)


func prompt_visible() -> bool:
	return _prompt.visible


func is_driving() -> bool:
	return mode == Mode.DRIVING


func _camera_for(v: RigidBody3D) -> Node3D:
	if not _cameras.has(v):
		var cam := VehicleCamera.new()
		add_child(cam)
		cam.setup(v)
		_cameras[v] = cam
	return _cameras[v]


func _physics_process(delta: float) -> void:
	var pressed := Input.is_action_just_pressed("interact")
	match mode:
		Mode.ON_FOOT:
			var near := _nearest_vehicle()
			_prompt.visible = near != null and player.can_interact()
			if _prompt.visible:
				_prompt.text = "E · Conducir"
				_prompt.global_position = near.door_global() + Vector3.UP * 2.0
				if pressed:
					_begin_enter(near)
		Mode.ENTERING:
			_t += delta
			if _t < walk_to_door_time:
				# Caminar hasta la puerta mirando al auto.
				var u := smoothstep(0.0, 1.0, _t / walk_to_door_time)
				player.global_transform = _from.interpolate_with(_door, u)
				player.set_clip("walk")
			else:
				# Sentarse: de la puerta al asiento.
				var u := smoothstep(0.0, 1.0, (_t - walk_to_door_time) / sit_time)
				player.global_transform = _door.interpolate_with(vehicle.seat_global(), u)
				player.set_clip("drive_sit")
				if u >= 1.0:
					_finish_enter()
		Mode.DRIVING:
			player.global_transform = vehicle.seat_global()
			var slow: bool = vehicle.speed_kmh() <= exit_max_kmh
			_prompt.visible = slow and vehicle.speed_kmh() < 3.0
			if _prompt.visible:
				_prompt.text = "E · Bajar"
				_prompt.global_position = vehicle.door_global() + Vector3.UP * 2.0
			if pressed and slow:
				_begin_exit()
		Mode.EXITING:
			_t += delta
			var u := smoothstep(0.0, 1.0, _t / exit_time)
			player.global_transform = _from.interpolate_with(_exit_to, u)
			player.set_clip("drive_sit" if u < 0.4 else "landing_light")
			if u >= 1.0:
				_finish_exit()


func _nearest_vehicle() -> RigidBody3D:
	var best: RigidBody3D = null
	var best_d := enter_range
	for v in get_tree().get_nodes_in_group("vehicles"):
		var d: float = player.global_position.distance_to(v.door_global())
		if d < best_d and v.driver == null:
			best_d = d
			best = v
	return best


func _begin_enter(v: RigidBody3D) -> void:
	vehicle = v
	mode = Mode.ENTERING
	_t = 0.0
	_prompt.visible = false
	var yaw: float = player._model.rotation.y # la orientación pasa del modelo al cuerpo
	player.begin_vehicle()
	_from = Transform3D(Basis(Vector3.UP, yaw), player.global_position)
	# Junto a la puerta, mirando hacia el auto.
	var door: Vector3 = v.door_global()
	var look := (v.global_position - door) * Vector3(1, 0, 1)
	_door = Transform3D(Basis(Vector3.UP, atan2(look.x, look.z)), door)
	player.play_gesture("interact", 1.6) # estira la mano a la manilla mientras llega


func _finish_enter() -> void:
	mode = Mode.DRIVING
	vehicle.set_driver(player)
	_camera_for(vehicle).activate()
	hud.show_for(vehicle)


func _begin_exit() -> void:
	mode = Mode.EXITING
	_t = 0.0
	_prompt.visible = false
	vehicle.set_driver(null)
	_from = player.global_transform
	var spot := find_exit_spot(vehicle)
	var away := (spot - vehicle.global_position) * Vector3(1, 0, 1)
	_exit_to = Transform3D(Basis(Vector3.UP, atan2(away.x, away.z)), spot)
	hud.hide_hud()


func _finish_exit() -> void:
	mode = Mode.ON_FOOT
	_camera_for(vehicle).deactivate()
	player.end_vehicle(_exit_to.origin, vehicle.global_transform.basis.z)
	vehicle = null


## Busca dónde bajar: lado del conductor, el otro lado, atrás, adelante, techo.
## Prueba una cápsula del tamaño del jugador y que haya suelo debajo.
func find_exit_spot(v: RigidBody3D) -> Vector3:
	var space := get_world_3d().direct_space_state
	var door: Vector3 = v.config.door
	var candidates := [door, Vector3(-door.x, door.y, door.z), Vector3(0, door.y, -3.2), Vector3(0, door.y, 3.2),
			door + Vector3(0.9, 0, 0), Vector3(-door.x - 0.9, door.y, door.z)]
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [v.get_rid(), player.get_rid()]
	for local in candidates:
		var p: Vector3 = v.to_global(local)
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 2.0)
		ray.exclude = [v.get_rid(), player.get_rid()]
		var ground := space.intersect_ray(ray)
		if ground.is_empty():
			continue
		var feet: Vector3 = ground.position + Vector3.UP * 0.05
		q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.95)
		if space.intersect_shape(q, 1).is_empty():
			return feet
	return v.global_position + Vector3.UP * 1.6 # último recurso: sobre el techo
