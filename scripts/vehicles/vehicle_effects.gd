extends Node
## VehicleEffects: ruedas (giro, dirección y suspensión), luces de freno y de
## reversa, y humo de neumáticos al derrapar. Todo sale del estado físico real.

var vehicle: RigidBody3D
var _wheels := {} # nombre → {node, spin, angle}
var _brake_mat: StandardMaterial3D
var _smoke: Array = []
var _extra_spins: Array = [] # ruedas sin física (tercer eje del articulado)
var _extra_angle := 0.0
var _trailer: Node3D # cuerpo trasero de un bus articulado
var _trailer_length := 5.0
var _trailer_angle := 0.0 # rad respecto del cuerpo delantero
var _trailer_yaw := 0.0 # rumbo del remolque en el mundo
var _trailer_ready := false
var _lightbar: Array = [] # materiales de los módulos de la baliza
var _blink := 0.0


func setup(v: RigidBody3D) -> void:
	vehicle = v
	for w in vehicle.physics.wheels:
		var node: Node3D = vehicle.model.get_node("Wheel_" + w.name)
		_wheels[w.name] = {"node": node, "spin": node.get_node("Spin"), "angle": 0.0}
	var tail := vehicle.model.find_child("BrakeLights", true, false).get_child(0) as MeshInstance3D
	_brake_mat = tail.material_override
	for n in vehicle.model.find_children("WheelExtra_*", "Node3D", true, false):
		_extra_spins.append(n.get_node("Spin"))
	_trailer = vehicle.model.get_node_or_null("Trailer")
	if _trailer:
		# Distancia de la rótula al eje del remolque (define cuánto tarda en alinearse).
		_trailer_length = 5.0
		for n in _trailer.get_children():
			if String(n.name).begins_with("WheelExtra_"):
				_trailer_length = maxf(absf((n as Node3D).position.z), 1.0)
	var bar: Node = vehicle.model.get_node_or_null("Lightbar")
	if bar:
		for n in bar.get_children():
			if String(n.name).begins_with("Blue"):
				_lightbar.append((n as MeshInstance3D).material_override)
	for wheel_name in ["RL", "RR"]:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.amount = 24
		p.lifetime = 0.9
		p.direction = Vector3(0, 1, 0)
		p.spread = 40.0
		p.initial_velocity_min = 0.4
		p.initial_velocity_max = 1.2
		p.gravity = Vector3(0, 0.6, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.6
		var m := BoxMesh.new()
		m.size = Vector3(0.18, 0.18, 0.18)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.83, 0.8, 0.45)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material = mat
		p.mesh = m
		p.position = _wheels[wheel_name].node.position + Vector3(0, -vehicle.config.wheel_radius * 0.8, 0)
		vehicle.model.add_child(p)
		_smoke.append(p)


func update(delta: float) -> void:
	var phys = vehicle.physics
	var r: float = vehicle.config.wheel_radius
	for w in phys.wheels:
		var e: Dictionary = _wheels[w.name]
		var node: Node3D = e.node
		# Suspensión: el centro de la rueda sigue al rayo (en coordenadas del modelo).
		var center: Vector3 = phys.wheel_center_local(w)
		node.position.y = center.y - vehicle.model.position.y
		if w.front:
			node.rotation.y = phys.steer
		# Giro según la velocidad real sobre el suelo (en el aire sigue girando).
		var surface: float = w.longitudinal if w.contact else vehicle.forward_speed()
		e.angle += surface * delta / r
		e.spin.rotation.x = e.angle
	if _trailer:
		_update_trailer(delta)
	_extra_angle += vehicle.forward_speed() * delta / r
	for spin in _extra_spins:
		spin.rotation.x = _extra_angle
	# Baliza: destella alternando lados mientras hay conductor.
	if not _lightbar.is_empty():
		_blink += delta
		for i in _lightbar.size():
			var on: bool = vehicle.driver != null and int(_blink * 6.0) % 2 == i % 2
			_lightbar[i].emission_energy_multiplier = 6.0 if on else (0.4 if vehicle.driver != null else 1.6)
	# Luces de freno: encendidas al frenar, con freno de mano o en reversa.
	var lit: bool = vehicle.brake > 0.05 or (vehicle.handbrake and vehicle.driver != null) or vehicle.transmission.gear < 0
	_brake_mat.emission_energy_multiplier = 4.0 if lit else 0.2
	# Humo: deslizamiento trasero alto con las ruedas en el suelo.
	var smoking: bool = phys.grounded and phys.slip > 3.2 and vehicle.speed_kmh() > 12.0
	for p in _smoke:
		p.emitting = smoking


## Remolque del articulado: sigue a la rótula como un acoplado (modelo cinemático).
## La velocidad lateral de la rótula, vista desde el remolque, lo hace girar hasta
## alinearse con el recorrido; en reversa tiende a cerrarse, como uno real.
func _update_trailer(delta: float) -> void:
	var body := vehicle.global_transform.basis
	var hitch_local := Vector3(0, 0, _trailer.position.z)
	var hitch_velocity: Vector3 = vehicle.linear_velocity + vehicle.angular_velocity.cross(body * hitch_local)
	var body_yaw := atan2(body.z.x, body.z.z)
	# El remolque conserva su rumbo en el mundo; solo lo cambia el arrastre de la rótula.
	if not _trailer_ready:
		_trailer_yaw = body_yaw
		_trailer_ready = true
	var left := Vector3(cos(_trailer_yaw), 0, -sin(_trailer_yaw))
	_trailer_yaw += hitch_velocity.dot(left) / _trailer_length * delta
	_trailer_angle = clampf(wrapf(_trailer_yaw - body_yaw, -PI, PI), -0.75, 0.75)
	_trailer_yaw = body_yaw + _trailer_angle # tope de la rótula (y teletransportes)
	_trailer.rotation.y = _trailer_angle
	vehicle.set_trailer_angle(_trailer_angle)


func trailer_angle() -> float:
	return _trailer_angle
