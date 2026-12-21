extends RefCounted
## VehicleSpawner: instancia los vehículos del proyecto (buses RED, taxis,
## patrullas de Carabineros, autos civiles, eléctricos y superdeportivos) tanto
## estacionados (conducibles con E) como en tráfico activo.
##
## Todo se calcula contra la red vial al construir, sin coordenadas fijas:
##   - estacionados junto a la solera izquierda de calles de un sentido (el
##     tráfico va por la derecha), dentro de la calzada, lejos de cruces y pasos
##     de cebra, con las cuatro esquinas de su huella sobre la calzada;
##   - ninguna huella se solapa con otra ni con lo registrado en SpatialOccupancy,
##     y cada estacionado queda registrado como caja "vehicle";
##   - superdeportivos cerca de La Moneda, la Plaza de Armas y la Alameda (anclas
##     tomadas de los nombres de calle de OSM);
##   - las patrullas estacionadas van al grupo "carabineros_parked".

const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const VehiclePresets := preload("res://scripts/vehicles/vehicle_presets.gd")
const VK := preload("res://scripts/kit/vehicle_kit.gd")
const Catalog := preload("res://scripts/kit/vehicle_catalog.gd")

## Calles donde no se estaciona (vías de servicio y enlaces).
const NO_PARKING_HIGHWAYS := ["service", "primary_link", "secondary_link", "trunk", "motorway"]
## Hasta la calzada de la Alameda (16,5 m por sentido; se estaciona junto al bandejón).
const MAX_PARKING_ROAD_WIDTH := 17.0
## Separación entre la huella y la solera (m).
const CURB_GAP := 0.15
## Holgura extra a cruces (sobre 0,9 × ancho de la calle más ancha del nodo) y a pasos de cebra (m).
const JUNCTION_GAP := 2.0
const CROSSING_GAP := 2.5

var _road: RefCounted
var _occupancy: RefCounted
var _junctions: Array = [] # [Vector2, ancho]
var _crossings: Array = [] # Vector2
var _placed: Array = [] # huellas ocupadas: {center, dir, half_len, half_w}
var _rejects := {} # motivo → cantidad de espacios descartados (se imprime al final)


func spawn_all(parent: Node3D, road_system: RefCounted, traffic: Node, importer: RefCounted, player_spawn: Vector3,
		occupancy: RefCounted = null) -> void:
	_road = road_system
	_occupancy = occupancy
	_placed.clear()
	_rejects.clear()
	_collect_junctions()
	_crossings.clear()
	for cr in importer.get("crossings") if importer.get("crossings") != null else []:
		_crossings.append(Vector2(float(cr.get("x", 0.0)), float(cr.get("z", 0.0))))
	var spawn2 := Vector2(player_spawn.x, player_spawn.z)

	# Superdeportivo estacionado junto al punto de inicio (conducible de inmediato con E).
	var spawn_super := VehiclePresets.supercar("ferrari")
	var super_fp := _footprint(spawn_super)
	var super_pos := Vector2(player_spawn.x - 3.2, player_spawn.z + 2.0)
	var super_dir := Vector2(-0.26, 0.965).normalized()
	var super_origin := super_pos - super_dir * float(super_fp.mid)
	var super_yaw := rad_to_deg(atan2(super_dir.x, super_dir.y))
	var super_y: float = player_spawn.y + spawn_super.wheel_drop + spawn_super.wheel_radius + 0.05
	spawn_vehicle(parent, spawn_super, Vector3(super_origin.x, super_y, super_origin.y), super_yaw, "SuperdeportivoSpawn")
	_placed.append({"center": super_pos, "dir": super_dir, "half_len": super_fp.len * 0.5, "half_w": super_fp.w * 0.5})
	if _occupancy != null:
		_occupancy.register_box("vehicle", super_pos, Vector2(super_fp.w, super_fp.len), super_yaw)

	# Estacionados cerca del jugador (conducibles de inmediato con E). Se reparten
	# en espacios a 12 m o más entre sí para que se vean varios a la vez.
	var parked_configs := [
		[VehiclePresets.sedan(), "Sedan"],
		[VehiclePresets.taxi(), "Taxi"],
		[VehiclePresets.taxi("taxi_midsize", "Taxi Mediano"), "TaxiMediano"],
		[VehiclePresets.taxi("taxi_old", "Taxi Antiguo"), "TaxiAntiguo"],
		[VehiclePresets.police("camaro"), "CarabinerosCamaro"],
		[VehiclePresets.police("suv"), "CarabinerosSuv"],
		[VehiclePresets.police("pickup"), "CarabinerosCamioneta"],
		[VehiclePresets.police("sedan"), "CarabinerosSedan"],
		[VehiclePresets.civilian("car_vw_golf"), "VolkswagenGolf"],
		[VehiclePresets.civilian("car_mazda3"), "Mazda3"],
		[VehiclePresets.civilian("car_hyundai_tucson"), "HyundaiTucson"],
		[VehiclePresets.civilian("car_chevrolet_onix"), "ChevroletOnix"],
		[VehiclePresets.electric("tesla"), "TeslaModel3"],
		[VehiclePresets.electric("byd"), "BydSeal"],
	]
	for pc in parked_configs:
		var v := _park(parent, pc[0], pc[1], spawn2, 12.0)
		if v != null and String(pc[1]).begins_with("Carabineros"):
			v.add_to_group("carabineros_parked")

	# Superdeportivos estacionados junto a hitos (calle OSM más cercana al ancla).
	var super_configs := [
		[VehiclePresets.supercar("lambo"), "LamborghiniHuracan", "Moneda"],
		[VehiclePresets.supercar("ferrari"), "FerrariF8", "Plaza de Armas"],
		[VehiclePresets.supercar("audi"), "AudiR8", "Avenida Libertador Bernardo O'Higgins"],
	]
	for sc in super_configs:
		var anchor := _street_anchor(String(sc[2]), spawn2)
		# 14 m entre centros: espacio libre delante y detrás.
		_park(parent, sc[0], sc[1], anchor, 14.0)

	# Buses estacionados en la Alameda, cada uno junto a un paradero Red distinto
	# (60 m o más entre paraderos elegidos), nunca en fila.
	var alameda := "Avenida Libertador Bernardo O'Higgins"
	var stops := _bus_stops(parent, alameda, _street_anchor(alameda, spawn2))
	var bus_configs := [
		[VehiclePresets.bus("rigid", 0), "BusRed506"],
		[VehiclePresets.bus("electric", 3), "BusRedElectrico516"],
		[VehiclePresets.bus("articulated", 1), "BusRedArticulado508"],
	]
	var used: Array = []
	for bc in bus_configs:
		var near := _street_anchor(alameda, spawn2)
		for s in stops:
			if used.all(func(u: Vector2) -> bool: return u.distance_to(s) > 60.0):
				near = s
				used.append(s)
				break
		_park(parent, bc[0], bc[1], near, 25.0)

	# Vehículos en tráfico activo circulando por Santiago Centro.
	var traffic_configs := [
		[VehiclePresets.bus("rigid", 2), "TraficoBus507", 26.0],
		[VehiclePresets.bus("electric", 4), "TraficoBus516", 28.0],
		[VehiclePresets.taxi(), "TraficoTaxi1", 34.0],
		[VehiclePresets.taxi("taxi_midsize", "Taxi Mediano"), "TraficoTaxi2", 34.0],
		[VehiclePresets.sedan(), "TraficoSedan1", 36.0],
		[VehiclePresets.civilian("car_vw_golf"), "TraficoGolf", 36.0],
		[VehiclePresets.police("sedan"), "TraficoCarabineros1", 36.0],
		[VehiclePresets.police("suv"), "TraficoCarabineros2", 34.0],
		[VehiclePresets.civilian("car_mazda3"), "TraficoMazda3", 35.0],
		[VehiclePresets.civilian("car_hyundai_tucson"), "TraficoTucson", 34.0],
		[VehiclePresets.civilian("car_chevrolet_onix"), "TraficoOnix", 35.0],
		[VehiclePresets.electric("tesla"), "TraficoTesla", 36.0],
		[VehiclePresets.electric("byd"), "TraficoByd", 35.0],
	]
	var lanes := _traffic_slots(importer, spawn2)
	var li := 0
	for tc in traffic_configs:
		var fp := _footprint(tc[0])
		while li < lanes.size():
			var cand: Dictionary = lanes[li]
			li += 2 # repartidos por la red, no en fila
			if float(cand.width) < fp.w + 1.2 or not _fits(cand.center, cand.dir, fp, true):
				continue
			var v := _spawn_at(parent, tc[0], tc[1], cand.center, cand.dir, fp)
			traffic.register_vehicle(v, cand.seg, cand.forward, tc[2])
			break
	print("[vehicles] %d vehículos ubicados; espacios descartados: %s" % [_placed.size(), _rejects])


## Huella de un modelo: largo, ancho (con espejos) y desplazamiento del centro
## geométrico respecto del origen del vehículo (centro entre ejes).
func _footprint(config: Resource) -> Dictionary:
	var s := VK.spec_of(Catalog.spec(config.model_key, config.model_params))
	var zf := VK.z_front(s)
	var zr := VK.z_rear(s)
	var mirrors := 0.5 if s.kind == "bus" else 0.28
	return {"len": zf - zr, "w": float(s.width) + mirrors, "mid": (zf + zr) * 0.5}


## Cruces: nodos OSM compartidos por dos o más calzadas vehiculares.
func _collect_junctions() -> void:
	_junctions.clear()
	for nid in _road.node_to_segments:
		var count := 0
		var w := 0.0
		var pos := Vector2.INF
		for sid in _road.node_to_segments[nid]:
			var seg: Dictionary = _road.segments[sid]
			if not seg.is_driveable:
				continue
			count += 1
			w = maxf(w, float(seg.width))
			# Los ids del JSON llegan como float: se comparan como int.
			var ids: Array = seg.node_ids
			for k in mini(ids.size(), (seg.points as PackedVector2Array).size()):
				if int(ids[k]) == int(nid):
					pos = seg.points[k]
					break
		if count >= 2 and pos != Vector2.INF:
			_junctions.append([pos, w])


## Paraderos Red (nodo RedBusStops de street_sign_system) junto a la calle
## `street`, ordenados por cercanía a `near`; si no hay, todos los paraderos.
func _bus_stops(parent: Node3D, street: String, near: Vector2) -> Array:
	var on_street: Array = []
	var all: Array = []
	var node := parent.find_child("RedBusStops", true, false)
	if node == null:
		return []
	for st in node.get_children():
		var p := Vector2((st as Node3D).global_position.x, (st as Node3D).global_position.z)
		all.append(p)
		if String(_road.nearest_driveable(Vector3(p.x, 0.0, p.y), 15.0).get("name", "")) == street:
			on_street.append(p)
	var out := on_street if not on_street.is_empty() else all
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(near) < b.distance_squared_to(near))
	return out


## Punto medio de la calle con ese nombre más cercana a `fallback`.
func _street_anchor(street: String, fallback: Vector2) -> Vector2:
	var best := fallback
	var best_d := INF
	for seg in _road.by_name.get(street, []):
		var pts: PackedVector2Array = seg.points
		var mid: Vector2 = pts[pts.size() / 2]
		var d := mid.distance_to(fallback)
		if d < best_d:
			best_d = d
			best = mid
	return best


## Estaciona `config` en el espacio libre más cercano a `near`. Con `spread` > 0
## exige esa distancia a los demás estacionados (para repartirlos).
func _park(parent: Node3D, config: Resource, vehicle_name: String, near: Vector2, spread: float) -> RigidBody3D:
	var fp := _footprint(config)
	var is_bus: bool = config.category == "bus"
	var slots := _parking_slots(fp, 10.0 if is_bus else 7.0)
	slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.center.distance_squared_to(near) < b.center.distance_squared_to(near))
	for sl in slots:
		if spread > 0.0 and _placed.any(func(p: Dictionary) -> bool: return p.center.distance_to(sl.center) < spread):
			continue
		if not _fits(sl.center, sl.dir, fp, false):
			continue
		return _spawn_at(parent, config, vehicle_name, sl.center, sl.dir, fp)
	push_warning("VehicleSpawner: sin espacio para estacionar %s" % vehicle_name)
	return null


## Espacios junto a la solera izquierda de calles de un sentido con 2+ pistas.
func _parking_slots(fp: Dictionary, min_width: float) -> Array:
	var out := []
	for seg in _road.driveable_segments:
		var w: float = seg.width
		if int(seg.oneway) == 0 or int(seg.lanes) < 2 or w < min_width or w > MAX_PARKING_ROAD_WIDTH or bool(seg.bus_only) \
				or String(seg.highway) in NO_PARKING_HIGHWAYS:
			continue
		var pts := _ordered(seg, int(seg.oneway) != -1)
		var lat: float = w * 0.5 - float(fp.w) * 0.5 - CURB_GAP
		var total := _length(pts)
		var hl: float = fp.len * 0.5
		var t: float = hl + 1.0
		while t <= total - hl - 1.0:
			# Rumbo = cuerda entre los extremos de la huella (tramos con puntos intermedios).
			var dir := (_point_at(pts, t + hl) - _point_at(pts, t - hl)).normalized()
			out.append({"center": _point_at(pts, t) + Vector2(dir.y, -dir.x) * lat, "dir": dir, "seg": seg})
			t += fp.len + 1.5
	return out


## Puntos del tramo en el sentido de marcha.
static func _ordered(seg: Dictionary, forward: bool) -> PackedVector2Array:
	var pts: PackedVector2Array = seg.points
	if forward:
		return pts
	var out := PackedVector2Array()
	for i in range(pts.size() - 1, -1, -1):
		out.append(pts[i])
	return out


static func _length(pts: PackedVector2Array) -> float:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	return total


## Punto a `s` metros a lo largo de la polilínea.
static func _point_at(pts: PackedVector2Array, s: float) -> Vector2:
	for i in pts.size() - 1:
		var d := pts[i].distance_to(pts[i + 1])
		if s <= d:
			return pts[i].lerp(pts[i + 1], s / maxf(d, 0.001))
		s -= d
	return pts[pts.size() - 1]


## Puntos de partida del tráfico: centro de pista a media cuadra, ordenados por
## cercanía al jugador.
func _traffic_slots(importer: RefCounted, near: Vector2) -> Array:
	var out := []
	for seg in _road.driveable_segments:
		if float(seg.length) < 35.0 or String(seg.highway) in ["service"] or float(seg.width) < 6.0:
			continue
		var p0: Vector2 = seg.points[0]
		if not importer.is_inside_sector(Vector3(p0.x, 0.0, p0.y), 5.0):
			continue
		var fwd: bool = int(seg.oneway) != -1
		var lane: PackedVector3Array = _road.get_lane_centerline(seg, fwd)
		if lane.size() < 2:
			continue
		var pts := PackedVector2Array()
		for q in lane:
			pts.append(Vector2(q.x, q.z))
		var mid := _length(pts) * 0.5
		var dir := (_point_at(pts, mid + 3.0) - _point_at(pts, mid - 3.0)).normalized()
		out.append({"center": _point_at(pts, mid), "dir": dir, "seg": seg, "forward": fwd, "width": float(seg.width)})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.center.distance_squared_to(near) < y.center.distance_squared_to(near))
	return out


## ¿Cabe la huella con centro `c` y rumbo `dir`? Esquinas sobre la calzada,
## fuera de cruces (y de pasos de cebra si está estacionado), sin tocar otras
## huellas ni lo registrado en SpatialOccupancy.
func _fits(c: Vector2, dir: Vector2, fp: Dictionary, moving: bool) -> bool:
	var hl: float = fp.len * 0.5
	var hw: float = fp.w * 0.5
	var side := Vector2(dir.y, -dir.x)
	if _road.signed_distance_to_road(c) > -0.5:
		return _reject("centro fuera de calzada")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if _road.signed_distance_to_road(c + dir * hl * sz + side * hw * sx) > 0.05:
				return _reject("esquina fuera de calzada")
	for j in _junctions:
		if c.distance_to(j[0]) < float(j[1]) * 0.9 + hl + (0.0 if moving else JUNCTION_GAP):
			return _reject("cruce")
	if not moving:
		for cr in _crossings:
			if c.distance_to(cr) < hl + CROSSING_GAP:
				return _reject("paso de cebra")
	for p in _placed:
		if _obb_overlap(c, dir, hl + 0.4, hw + 0.3, p.center, p.dir, p.half_len, p.half_w):
			return _reject("otro vehículo")
	if _occupancy != null:
		# Tres círculos a lo largo de la huella contra cajas, polígonos y círculos.
		for k in [-1.0, 0.0, 1.0]:
			if not _occupancy.is_free(c + dir * (hl - hw) * k, hw, null, 0.0, true):
				return _reject("ocupado")
	return true


func _reject(reason: String) -> bool:
	_rejects[reason] = int(_rejects.get(reason, 0)) + 1
	return false


## Solape de dos rectángulos orientados (ejes separadores).
static func _obb_overlap(c1: Vector2, d1: Vector2, l1: float, w1: float, c2: Vector2, d2: Vector2, l2: float, w2: float) -> bool:
	var s1 := Vector2(d1.y, -d1.x)
	var s2 := Vector2(d2.y, -d2.x)
	var t := c2 - c1
	for axis in [d1, s1, d2, s2]:
		var r1 := l1 * absf(d1.dot(axis)) + w1 * absf(s1.dot(axis))
		var r2 := l2 * absf(d2.dot(axis)) + w2 * absf(s2.dot(axis))
		if absf(t.dot(axis)) > r1 + r2:
			return false
	return true


func _spawn_at(parent: Node3D, config: Resource, vehicle_name: String, center: Vector2, dir: Vector2, fp: Dictionary) -> RigidBody3D:
	# El origen del vehículo es el centro entre ejes: se corre desde el centro de la huella.
	var origin: Vector2 = center - dir * float(fp.mid)
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	var y: float = config.wheel_drop + config.wheel_radius + 0.15
	var v := spawn_vehicle(parent, config, Vector3(origin.x, y, origin.y), yaw, vehicle_name)
	_placed.append({"center": center, "dir": dir, "half_len": fp.len * 0.5, "half_w": fp.w * 0.5})
	if _occupancy != null:
		_occupancy.register_box("vehicle", center, Vector2(fp.w, fp.len), yaw)
	return v


static func spawn_vehicle(parent: Node3D, config: Resource, pos: Vector3, yaw_deg: float, vehicle_name: String) -> RigidBody3D:
	var v: RigidBody3D = Vehicle.new()
	v.name = vehicle_name
	v.config = config
	parent.add_child(v)
	v.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos)
	return v
