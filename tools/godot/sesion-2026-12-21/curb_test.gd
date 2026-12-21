extends SceneTree
## Prueba de solera: cada vehículo acelera contra un escalón de 0,145 m (la
## lámina de colisión de las veredas) de frente y en ángulo. Mide si lo sube,
## si queda trabado y cuánto salta o cabecea.

const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const Presets := preload("res://scripts/vehicles/vehicle_presets.gd")

const CURB_H := 0.145
const CURB_Z := 14.0

var _held := {}


func _initialize() -> void:
	for a in ["move_forward", "move_back", "move_left", "move_right", "jump", "run"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
	physics_frame.connect(func():
		for a in _held:
			if not Input.is_action_pressed(a):
				Input.action_press(a))
	_run.call_deferred()


func _box(size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	b.position = pos
	root.add_child(b)


func _run() -> void:
	_box(Vector3(200, 1, 200), Vector3(0, -0.5, 0))
	# Vereda: losa de 6 m de ancho cuyo borde (solera) cruza el camino en z = CURB_Z.
	_box(Vector3(200, CURB_H, 6.0), Vector3(0, CURB_H * 0.5, CURB_Z + 3.0))
	var cases := [["sedan", Presets.sedan()], ["super_lambo", Presets.supercar("lambo")],
			["car_hyundai_tucson", Presets.civilian("car_hyundai_tucson")], ["bus_rigid", Presets.bus("rigid", 0)]]
	for c in cases:
		for ang in [0.0, 25.0]:
			await _try(c[0], c[1], ang)
	print("[curb] fin")
	quit(0)


func _try(key: String, cfg: Resource, ang: float) -> void:
	var v: RigidBody3D = Vehicle.new()
	v.config = cfg
	root.add_child(v)
	var start_z := -6.0 if cfg.category != "bus" else -14.0
	v.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(ang)), Vector3(0, 1.0, start_z))
	for i in 90:
		await physics_frame
	var rest_y: float = v.global_position.y
	var driver := Node3D.new()
	root.add_child(driver)
	v.set_driver(driver)
	_held["move_forward"] = true
	Input.action_press("move_forward")
	var max_up := 0.0
	var max_pitch := 0.0
	var speed_at_curb := -1.0
	var t := 0.0
	var passed := false
	while t < 12.0:
		await physics_frame
		t += 1.0 / 60.0
		# Solo hasta ~20 km/h: el caso es subir la solera despacio, como al estacionar.
		if v.speed_kmh() > 20.0:
			_held.erase("move_forward")
			Input.action_release("move_forward")
		elif not _held.has("move_forward"):
			_held["move_forward"] = true
			Input.action_press("move_forward")
		var front_z: float = (v.global_transform * Vector3(0, 0, 1.5)).z
		if speed_at_curb < 0.0 and front_z > CURB_Z:
			speed_at_curb = v.speed_kmh()
		max_up = maxf(max_up, v.linear_velocity.y)
		max_pitch = maxf(max_pitch, rad_to_deg(absf(asin(clampf(v.global_transform.basis.z.y, -1, 1)))))
		if v.global_position.z > CURB_Z + 2.5:
			passed = true
			break
	_held.erase("move_forward")
	Input.action_release("move_forward")
	var up: float = v.global_transform.basis.y.dot(Vector3.UP)
	print("[curb] %-18s %3.0f° %s  t=%.1fs  v_solera=%.0f km/h  salto_vy=%.2f m/s  cabeceo=%.1f°  derecho=%s" % [key, ang,
			"SUBE " if passed else "TRABA", t, speed_at_curb, max_up, max_pitch, up > 0.95])
	v.set_driver(null)
	driver.queue_free()
	v.queue_free()
	for i in 20:
		await physics_frame
