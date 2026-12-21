extends Node3D
## TrafficLightSystem: semáforos estilo Santiago de Chile (poste negro/grafito
## con brazo en voladizo y luces Rojo/Amarillo/Verde) agrupados por intersección
## con fases coordinadas Norte-Sur / Este-Oeste.

const LP := preload("res://scripts/lowpoly.gd")
## Geometría del poste y las cabezas: fur-traffic-light-01 (scripts/kit/furniture_kit.gd).
const KF := preload("res://scripts/kit/furniture_kit.gd")

const CYCLE_GREEN := 12.0
const CYCLE_YELLOW := 2.5
const CLUSTER_RADIUS := 18.0

var clusters: Array = []
var _timer := 0.0
var _road_system: RefCounted
var _occupancy: RefCounted

var _mat_red_on: Material
var _mat_yellow_on: Material
var _mat_green_on: Material
## Lente apagado por color (rojo, ámbar, verde): tono oscuro de su color.
var _mat_off: Array = []


func setup(osm_signals: Array, importer: RefCounted, road_system: RefCounted = null, occupancy: RefCounted = null) -> void:
	name = "TrafficLightSystem"
	_road_system = road_system
	_occupancy = occupancy
	_mat_red_on = KF.lens_on(0)
	_mat_yellow_on = KF.lens_on(1)
	_mat_green_on = KF.lens_on(2)
	for key in KF.LENSES:
		_mat_off.append(KF.material(key))

	# Agrupar semáforos cercanos en un controlador por intersección.
	for sig in osm_signals:
		var pos := Vector3(float(sig.get("x", 0.0)), 0.0, float(sig.get("z", 0.0)))
		if not importer.is_inside_sector(pos, 25.0):
			continue
		var cluster: Dictionary = {}
		for c in clusters:
			if (c.center as Vector3).distance_to(pos) < CLUSTER_RADIUS:
				cluster = c
				break
		if cluster.is_empty():
			cluster = {
				"center": pos,
				"phase_offset": fmod(absf(pos.x * 0.13 + pos.z * 0.07), CYCLE_GREEN * 2.0),
				"ns_state": "green",
				"ew_state": "red",
				"ns_bulbs": [],
				"ew_bulbs": [],
			}
			clusters.append(cluster)
		_spawn_signal_pole(pos, cluster)


func _spawn_signal_pole(pos: Vector3, cluster: Dictionary) -> void:
	# Colocar un poste de semáforo en la esquina cercana, reservando espacio sin choques.
	var c2 := Vector2(pos.x + 5.2, pos.z + 5.2)
	if _occupancy != null:
		var res: Variant = _occupancy.try_reserve_circle("TrafficLight", c2, 1.5, _road_system, 1.1, true, 5.5)
		if res == null:
			return
		c2 = res
	elif _road_system != null:
		c2 = _road_system.push_off_road(c2, 1.1)
	var corner := Vector3(c2.x, 0.14, c2.y)
	var holder := Node3D.new()
	holder.position = corner
	add_child(holder)

	# Poste, brazo y cabezas principal (Norte-Sur) y secundaria (Este-Oeste).
	var b := KF.spawn(holder, KF.traffic_light_parts())
	cluster.ns_bulbs.append([b.ns_r, b.ns_y, b.ns_g])
	cluster.ew_bulbs.append([b.ew_r, b.ew_y, b.ew_g])


func _process(delta: float) -> void:
	_timer += delta
	var full := (CYCLE_GREEN + CYCLE_YELLOW) * 2.0
	for c in clusters:
		var t := fmod(_timer + float(c.phase_offset), full)
		var ns := "red"
		var ew := "red"
		if t < CYCLE_GREEN:
			ns = "green"
			ew = "red"
		elif t < CYCLE_GREEN + CYCLE_YELLOW:
			ns = "yellow"
			ew = "red"
		elif t < CYCLE_GREEN * 2.0 + CYCLE_YELLOW:
			ns = "red"
			ew = "green"
		else:
			ns = "red"
			ew = "yellow"

		if ns != c.ns_state:
			c.ns_state = ns
			_apply_bulbs(c.ns_bulbs, ns)
		if ew != c.ew_state:
			c.ew_state = ew
			_apply_bulbs(c.ew_bulbs, ew)


func _apply_bulbs(bulb_groups: Array, state: String) -> void:
	for grp in bulb_groups:
		grp[0].material_override = _mat_red_on if state == "red" else _mat_off[0]
		grp[1].material_override = _mat_yellow_on if state == "yellow" else _mat_off[1]
		grp[2].material_override = _mat_green_on if state == "green" else _mat_off[2]


func is_red_for(pos: Vector3, travel_dir: Vector3) -> bool:
	var best_c: Dictionary = {}
	var best_d := 22.0
	for c in clusters:
		var d := (c.center as Vector3).distance_to(Vector3(pos.x, 0.0, pos.z))
		if d < best_d:
			best_d = d
			best_c = c
	if best_c.is_empty():
		return false
	var ns_major := absf(travel_dir.z) >= absf(travel_dir.x)
	var st: String = best_c.ns_state if ns_major else best_c.ew_state
	return st == "red" or st == "yellow"


func pedestrian_can_cross(pos: Vector3) -> bool:
	for c in clusters:
		if (c.center as Vector3).distance_to(Vector3(pos.x, 0.0, pos.z)) < 20.0:
			return c.ns_state == "green" or c.ew_state == "green"
	return true

