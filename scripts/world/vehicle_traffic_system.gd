extends Node
## VehicleTrafficSystem: conduce los vehículos de tráfico IA usando la física
## real de VehicleController (scripts/vehicles/vehicle.gd), siguiendo pistas
## de RoadSystem, respetando sentidos únicos, semáforos y distancia entre vehículos.

const VK := preload("res://scripts/kit/vehicle_kit.gd")
const Catalog := preload("res://scripts/kit/vehicle_catalog.gd")

var road_system: RefCounted
var traffic_lights: Node3D
var importer: RefCounted

var _agents: Array = []
var _rng := RandomNumberGenerator.new()


func setup(p_road_system: RefCounted, p_traffic_lights: Node3D, p_importer: RefCounted) -> void:
	name = "VehicleTrafficSystem"
	road_system = p_road_system
	traffic_lights = p_traffic_lights
	importer = p_importer
	_rng.seed = 20261221


func register_vehicle(v: RigidBody3D, seg: Dictionary, forward: bool, cruise_kmh := 32.0) -> void:
	# Medidas del vehículo (ficha del catálogo): ancho con espejos y largo.
	var s := VK.spec_of(Catalog.spec(v.config.model_key, v.config.model_params))
	var half_w: float = float(s.width) * 0.5 + (0.25 if s.kind == "bus" else 0.14)
	var length: float = VK.z_front(s) - VK.z_rear(s)
	var wps := _lane(seg, forward, half_w)
	if wps.size() < 2:
		return
	v.ai_enabled = true
	v.can_sleep = false
	v.sleeping = false
	_agents.append({
		"vehicle": v,
		"seg": seg,
		"forward": forward,
		"waypoints": wps,
		"wp_idx": _next_waypoint(wps, v),
		"cruise_kmh": cruise_kmh,
		"half_w": half_w,
		"length": length,
	})


## Primer punto de la pista que queda delante del vehículo (puede nacer a media cuadra).
func _next_waypoint(wps: PackedVector3Array, v: RigidBody3D) -> int:
	var pos := v.global_position
	var fwd := v.global_transform.basis.z
	for i in range(1, wps.size()):
		var d := wps[i] - pos
		d.y = 0.0
		if d.dot(fwd) > 2.0:
			return i
	return wps.size() - 1


## Línea de pista de RoadSystem acercada al eje cuando el vehículo no cabe: el
## borde de la huella queda al menos 0,2 m dentro de la calzada.
func _lane(seg: Dictionary, forward: bool, half_w: float) -> PackedVector3Array:
	var wps: PackedVector3Array = road_system.get_lane_centerline(seg, forward)
	var pts: PackedVector2Array = seg.points
	if wps.size() != pts.size():
		return wps
	var max_off := maxf(float(seg.width) * 0.5 - half_w - 0.2, 0.0)
	for i in wps.size():
		var c: Vector2 = pts[i] if forward else pts[pts.size() - 1 - i]
		var off := Vector2(wps[i].x, wps[i].z) - c
		if off.length() > max_off:
			var p := c + off.normalized() * max_off
			wps[i] = Vector3(p.x, wps[i].y, p.y)
	return wps


func _physics_process(_delta: float) -> void:
	for i in range(_agents.size() - 1, -1, -1):
		var ag: Dictionary = _agents[i]
		var v: RigidBody3D = ag.vehicle
		if not is_instance_valid(v) or v.driver != null or not v.ai_enabled:
			if is_instance_valid(v):
				v.ai_enabled = false
			_agents.remove_at(i)
			continue
		_update_agent(ag)


func _update_agent(ag: Dictionary) -> void:
	var v: RigidBody3D = ag.vehicle
	var wps: PackedVector3Array = ag.waypoints
	var idx: int = ag.wp_idx
	if idx >= wps.size():
		if not _advance_segment(ag):
			v.ai_throttle = 0.0
			v.ai_brake = 1.0
			v.ai_handbrake = true
			return
		wps = ag.waypoints
		idx = ag.wp_idx

	var target := wps[idx]
	var pos := v.global_position
	var to_target := target - pos
	to_target.y = 0.0
	var dist := to_target.length()

	# Radio de llegada: los vehículos largos llegan hasta el cruce antes de doblar.
	var reach := 4.5
	if float(ag.length) > 6.0 and idx == wps.size() - 1:
		reach = 2.0
	if dist < reach:
		ag.wp_idx += 1
		if ag.wp_idx >= wps.size():
			_advance_segment(ag)
		return

	var fwd := v.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := v.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	var dir := to_target / dist
	# En vehicle.gd: move_left positivo gira a la izquierda; right.dot(dir) > 0 significa objetivo a la derecha (+X es izquierda en vehículo mirando +Z? Verifiquemos: Basis.x es izquierda del vehículo cuando +Z es frente!)
	var steer := clampf(right.dot(dir) * 2.2, -1.0, 1.0)

	var must_stop := false
	# Semáforo rojo al acercarse al final del segmento.
	if idx >= wps.size() - 2 and dist < 20.0 and traffic_lights != null:
		if traffic_lights.is_red_for(pos + fwd * 4.0, fwd):
			must_stop = true

	# Evitar colisión con otro vehículo adelante.
	if not must_stop:
		must_stop = _vehicle_ahead(v, pos, fwd, float(ag.half_w), float(ag.length))

	var spd_kmh: float = v.speed_kmh()
	var cruise: float = ag.cruise_kmh
	if must_stop:
		v.ai_throttle = 0.0
		v.ai_brake = 1.0
		v.ai_handbrake = spd_kmh < 2.0
	elif spd_kmh > cruise:
		v.ai_throttle = 0.0
		v.ai_brake = 0.25
		v.ai_handbrake = false
	else:
		var gain := clampf((cruise - spd_kmh) / cruise, 0.25, 0.85)
		v.ai_throttle = gain
		v.ai_brake = 0.0
		v.ai_handbrake = false
	v.ai_steer = steer
	v.ai_reverse = false


func _vehicle_ahead(self_v: RigidBody3D, pos: Vector3, fwd: Vector3, half_w: float, length: float) -> bool:
	# Solo lo que está en la propia pista: distancia a lo largo y desvío lateral
	# (antes bastaba el ángulo, y un auto estacionado en la pista vecina dejaba
	# detenido para siempre a un bus, cuyo centro queda 6 m detrás del frente).
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	for other in get_tree().get_nodes_in_group("vehicles"):
		if other == self_v:
			continue
		var dvec: Vector3 = (other as Node3D).global_position - pos
		var along := dvec.dot(fwd)
		if along > 0.5 and along < length * 0.5 + 11.0 and absf(dvec.dot(side)) < half_w + 1.2:
			return true
	return false


func _advance_segment(ag: Dictionary) -> bool:
	var seg: Dictionary = ag.seg
	var nids: Array = seg.node_ids
	if nids.is_empty():
		return false
	var end_nid: int = int(nids[nids.size() - 1] if ag.forward else nids[0])
	var candidates: Array = road_system.node_to_segments.get(end_nid, [])
	var options: Array = []

	for sid in candidates:
		if sid == seg.id:
			continue
		var cseg: Dictionary = road_system.segments[sid]
		if not cseg.is_driveable:
			continue
		var cnids: Array = cseg.node_ids
		if cnids.size() < 2:
			continue
		var enter_from_start := int(cnids[0]) == end_nid
		var enter_from_end := int(cnids[cnids.size() - 1]) == end_nid
		if not enter_from_start and not enter_from_end:
			continue
		# No entrar a calles donde el vehículo no cabe (vías de servicio con buses).
		if float(cseg.width) < float(ag.half_w) * 2.0 + 1.0:
			continue
		var ow: int = cseg.oneway
		if enter_from_start and ow != -1:
			var end_pt: Vector2 = cseg.points[cseg.points.size() - 1]
			if importer.is_inside_sector(Vector3(end_pt.x, 0.0, end_pt.y), 25.0):
				options.append([cseg, true])
		elif enter_from_end and ow != 1:
			var start_pt: Vector2 = cseg.points[0]
			if importer.is_inside_sector(Vector3(start_pt.x, 0.0, start_pt.y), 25.0):
				options.append([cseg, false])

	if options.is_empty():
		return false

	var pick: Array = options[_rng.randi() % options.size()]
	ag.seg = pick[0]
	ag.forward = pick[1]
	ag.waypoints = _lane(ag.seg, ag.forward, float(ag.half_w))
	# Vehículos largos: pasan por el punto de entrada de la calle nueva (dentro
	# del cruce) antes de enfilarla, así abren la curva y la cola no corta la esquina.
	ag.wp_idx = 0 if float(ag.length) > 6.0 else 1
	return ag.waypoints.size() >= 2
