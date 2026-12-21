extends SceneTree
## Prueba de conducción de TODOS los vehículos del catálogo, uno por uno, sobre
## un suelo plano. Mide el manejo y lo compara con rangos por clase:
##   reposo      queda derecho, con las ruedas en el suelo, a la altura esperada
##   0→50        segundos hasta 50 km/h (acelerador a fondo)
##   frenado     metros hasta detenerse desde 50 km/h
##   radio       radio de giro (m) con el volante a tope a ~15 km/h
##   inclinación balanceo máximo de la carrocería en ese giro (grados)
##   reversa     retrocede al mantener el freno detenido
##   remolque    (articulado) ángulo del remolque durante el giro
## Complementa las pruebas V1–V14 del modo captura (que usan el sedán).
##
## Uso:  python3 tools/asset_pipeline/assetctl.py drive
## Sale con código 1 si algún vehículo queda fuera de rango. Para un vehículo
## nuevo: agregarlo a `_cases()` con su clase. Ver docs/TESTING_GUIDELINES.md.

const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const Presets := preload("res://scripts/vehicles/vehicle_presets.gd")

## Rangos objetivo por clase: [mín, máx]. Son de juego, no de simulador: los
## autos aceleran y doblan más que uno real (manejo ágil a propósito), pero cada
## clase debe sentirse distinta y en el orden correcto (auto < patrulla grande
## < bus < articulado en peso; deportivo el más rápido).
const TARGETS := {
	"car": {"t50": [2.0, 5.0], "brake": [5.0, 16.0], "radius": [3.5, 7.5], "roll": [0.0, 9.0]},
	"sport": {"t50": [1.4, 3.2], "brake": [5.0, 16.0], "radius": [4.2, 8.0], "roll": [0.0, 7.0]},
	"truck": {"t50": [2.6, 6.5], "brake": [6.0, 18.0], "radius": [4.8, 9.0], "roll": [0.0, 11.0]},
	"bus": {"t50": [6.5, 13.0], "brake": [9.0, 24.0], "radius": [9.0, 14.0], "roll": [0.0, 8.0]},
	"bus_long": {"t50": [8.0, 16.0], "brake": [9.0, 26.0], "radius": [9.5, 16.0], "roll": [0.0, 8.0]},
}

var _failed := 0
## Acciones mantenidas: se vuelven a presionar en cada paso de física porque Godot
## suelta todas las teclas cuando la ventana pierde el foco (otra ventana de Godot
## o del usuario), y eso dejaba autos sin acelerar o sin doblar a mitad de prueba.
var _held := {}


func _initialize() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "run"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	physics_frame.connect(_reassert)
	_run.call_deferred()


func _press(action: String) -> void:
	_held[action] = true
	Input.action_press(action)


func _release(action: String) -> void:
	_held.erase(action)
	Input.action_release(action)


func _reassert() -> void:
	for action in _held:
		if not Input.is_action_pressed(action):
			Input.action_press(action)


func _cases() -> Array:
	return [["sedan", "car", Presets.sedan()], ["taxi_compact", "car", Presets.taxi()],
			["taxi_midsize", "car", Presets.taxi("taxi_midsize", "Taxi Mediano")], ["taxi_old", "car", Presets.taxi("taxi_old", "Taxi Antiguo")],
			["police_sedan", "car", Presets.police("sedan")], ["police_suv", "truck", Presets.police("suv")],
			["police_pickup", "truck", Presets.police("pickup")], ["police_camaro", "sport", Presets.police("camaro")],
			["bus_rigid", "bus", Presets.bus("rigid", 0)], ["bus_electric", "bus", Presets.bus("electric", 3)],
			["bus_articulated", "bus_long", Presets.bus("articulated", 1)],
			["super_lambo", "sport", Presets.supercar("lambo")], ["super_ferrari", "sport", Presets.supercar("ferrari")],
			["super_audi", "sport", Presets.supercar("audi")], ["car_vw_golf", "car", Presets.civilian("car_vw_golf")],
			["car_mazda3", "car", Presets.civilian("car_mazda3")], ["car_hyundai_tucson", "car", Presets.civilian("car_hyundai_tucson")],
			["car_chevrolet_onix", "car", Presets.civilian("car_chevrolet_onix")], ["ev_tesla_model3", "sport", Presets.electric("tesla")],
			["ev_byd_seal", "sport", Presets.electric("byd")]]


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000, 1, 4000)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	root.add_child(ground)
	print("[drive]      %-16s %-9s %7s %8s %7s %6s %8s" % ["vehículo", "clase", "0→50 s", "frena m", "radio m", "incl °", "reversa"])
	var cases := _cases()
	for c in cases:
		await _drive(c[0], c[1], c[2])
	print("[drive] %d vehículos probados, %d con fallas" % [cases.size(), _failed])
	quit(1 if _failed > 0 else 0)


func _check(problems: Array, target: Dictionary, key: String, value: float, label: String) -> void:
	var r: Array = target[key]
	if value < float(r[0]) or value > float(r[1]):
		problems.append("%s %.1f fuera de rango [%s, %s]" % [label, value, r[0], r[1]])


func _drive(key: String, klass: String, config: Resource) -> void:
	var target: Dictionary = TARGETS[klass]
	var v: RigidBody3D = Vehicle.new()
	v.config = config
	root.add_child(v)
	v.global_position = Vector3(0, 1.2, 0)
	var problems := []
	await _wait(2.0)
	var rest_y: float = v.global_position.y
	var up: float = v.global_transform.basis.y.dot(Vector3.UP)
	if up < 0.98:
		problems.append("no queda derecho en reposo (inclinación %.0f°)" % rad_to_deg(acos(clampf(up, -1, 1))))
	if not v.physics.grounded:
		problems.append("las ruedas no tocan el suelo")
	var expected: float = config.wheel_drop + config.wheel_radius
	if absf(rest_y - expected) > 0.2:
		problems.append("altura de reposo %.2f m (esperada ≈ %.2f)" % [rest_y, expected])
	var driver := Node3D.new()
	root.add_child(driver)
	v.set_driver(driver)

	# 0 → 50 km/h.
	_press("move_forward")
	var t50 := 0.0
	while v.speed_kmh() < 50.0 and t50 < 25.0:
		await physics_frame
		t50 += 1.0 / 60.0
	if t50 >= 25.0:
		problems.append("no llega a 50 km/h en 25 s (va a %.0f)" % v.speed_kmh())
	else:
		_check(problems, target, "t50", t50, "0→50 km/h en s")
	# Frenado desde 50 km/h.
	_release("move_forward")
	_press("move_back")
	var from: Vector3 = v.global_position
	var bt := 0.0
	while v.forward_speed() > 0.3 and bt < 15.0:
		await physics_frame
		bt += 1.0 / 60.0
	var brake_dist: float = from.distance_to(v.global_position)
	if bt >= 15.0:
		problems.append("no se detiene en 15 s")
	else:
		_check(problems, target, "brake", brake_dist, "frenado desde 50 km/h en m")
	# Reversa: mantener el freno detenido.
	await _wait(2.5)
	var back: float = v.forward_speed()
	if back > -0.5:
		problems.append("no da reversa (%.1f m/s)" % back)
	_release("move_back")
	_press("move_forward")
	await _wait(1.5)

	# Radio de giro: volante a tope a ~15 km/h (acelerador a pulsos).
	_press("move_left")
	var sum_v := 0.0
	var sum_w := 0.0
	var samples := 0
	var roll := 0.0
	var bend := 0.0
	for i in 60 * 9:
		if v.speed_kmh() < 15.0:
			_press("move_forward")
		else:
			_release("move_forward")
		await physics_frame
		if i > 60 * 3:
			sum_v += absf(v.forward_speed())
			sum_w += absf(v.angular_velocity.y)
			samples += 1
			roll = maxf(roll, rad_to_deg(absf(asin(clampf(v.global_transform.basis.x.y, -1.0, 1.0)))))
			if v.model.get_node_or_null("Trailer"):
				bend = maxf(bend, rad_to_deg(absf(v.effects.trailer_angle())))
	_release("move_left")
	_release("move_forward")
	var radius: float = sum_v / maxf(sum_w, 0.0001) if samples > 0 else INF
	_check(problems, target, "radius", radius, "radio de giro en m")
	_check(problems, target, "roll", roll, "inclinación en el giro en °")
	if v.global_transform.basis.y.dot(Vector3.UP) < 0.9:
		problems.append("se vuelca al doblar")
	var extra := ""
	if v.model.get_node_or_null("Trailer"):
		extra = " · remolque %.0f°" % bend
		if bend < 5.0:
			problems.append("el remolque no se dobla (%.1f°)" % bend)
	print("[drive] %s %-16s %-9s %7.1f %8.1f %7.1f %6.1f %8.1f%s" % ["FAIL" if problems.size() > 0 else "ok  ", key, klass, t50, brake_dist,
			radius, roll, back, extra])
	for p in problems:
		print("        ERROR ", p)
	if problems.size() > 0:
		_failed += 1
	v.set_driver(null)
	driver.queue_free()
	v.queue_free()
	await _wait(0.3)
