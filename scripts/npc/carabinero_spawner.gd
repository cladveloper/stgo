extends RefCounted
## Pone Carabineros (chr-carabinero-01 + scripts/npc/carabinero_npc.gd) en Santiago
## Centro: parejas de patrulla en paseos peatonales y veredas, tránsito en esquinas,
## guardia en las puertas de la Catedral y de la Casa Central de la U. de Chile, y
## parejas junto a las patrullas estacionadas. Cada puesto se reserva en SpatialOccupancy (nunca en la calzada).
## La guardia de La Moneda la pone civic_district_builder.gd (chr-carabinero-guard-01).
## Lo llama scripts/world/npc_spawner.gd.

const Npc := preload("res://scripts/npc/carabinero_npc.gd")
const Model := preload("res://asset-library/characters/chr-carabinero-01/source/generator.gd")
const Catedral := preload("res://asset-library/buildings/bld-catedral-santiago-01/source/generator.gd")

## Parejas de contexturas distintas (índices de CARABINEROS): grandote con chico,
## gordo con flaco, alto con bajita…
const PAIRS := [[9, 4], [0, 2], [1, 6], [7, 11], [8, 5], [3, 10]]
## Variantes de tránsito (chaleco reflectante).
const TRAFFIC := [3, 10, 6]
## Alto (para cápsula y hurtbox) por variante, del control de calidad.
const HEIGHTS := [1.69, 1.94, 1.87, 1.51, 1.53, 1.78, 1.49, 1.62, 1.73, 1.98, 1.6, 1.71]
## Lugares que se quieren con patrulla (x, z): Plaza de Armas, Alameda frente a la
## U. de Chile y Alameda frente a La Moneda. El primero de la lista es el inicio del jugador.
const LANDMARKS := [Vector2(259.5, -317.5), Vector2(213.5, 395.0), Vector2(-53.0, 300.0)]
## Puertas con guardia: [nodo del edificio en world_root, puerta en local del
## edificio, eje de la fachada en local, variantes a cada lado, separación desde
## el eje (m)]. Se leen del nodo
## construido: siguen al edificio si cambia su huella. Casa Central U. de Chile:
## fachada +Z, medio fondo 25 m (santiago_world_manager.gd); la estatua de Andrés
## Bello va al centro, frente a la puerta: los guardias se abren a 4,6 m. Catedral: fachada +X
## en front_x, portal en axis_z (DEFAULTS de su generador).
const DOORS := [
	["UniversidadDeChile", Vector3(0, 0, 26.8), Vector3(0, 0, 1), [8, 1], 4.6],
	["CatedralMetropolitana", Vector3(Catedral.DEFAULTS.front_x + 2.2, 0, Catedral.DEFAULTS.axis_z), Vector3(1, 0, 0), [1, 9], 2.6],
]

var placed: Array = []
var _parent: Node3D
var _player: Node3D
var _occ: RefCounted
var _roads: RefCounted
var _n := 0


func spawn_all(parent: Node3D, player: Node3D, ped_nav: RefCounted, occupancy: RefCounted, road_system: RefCounted,
		player_spawn: Vector3) -> void:
	_parent = parent
	_player = player
	_occ = occupancy
	_roads = road_system
	var spawn2 := Vector2(player_spawn.x, player_spawn.z)
	# Patrullas: primero paseos peatonales (Ahumada, Estado, Huérfanos…), después
	# veredas cerca del inicio del jugador y de cada lugar emblemático.
	var paseos: Array = ped_nav.paseo_routes.duplicate()
	paseos.sort_custom(func(a: Array, b: Array) -> bool: return _dist(a, spawn2) < _dist(b, spawn2))
	var walks: Array = ped_nav.sidewalk_routes
	var picks: Array = []
	for r in paseos.slice(0, 3):
		picks.append(r)
	for target in [spawn2] + LANDMARKS:
		var best: Array = []
		for r in walks:
			if not picks.has(r) and (best.is_empty() or _dist(r, target) < _dist(best, target)):
				best = r
		if not best.is_empty():
			picks.append(best)
	for i in mini(picks.size(), PAIRS.size()):
		_patrol_pair(picks[i], PAIRS[i])
	# Tránsito: esquinas de manzana cercanas al inicio, mirando hacia la calle.
	var corners: Array = walks.duplicate()
	corners.sort_custom(func(a: Array, b: Array) -> bool: return _dist(a, spawn2) < _dist(b, spawn2))
	var t := 0
	for r in corners:
		if t >= TRAFFIC.size():
			break
		var corner: Vector3 = r[0]
		var out := corner - _centroid(r)
		out.y = 0.0
		if _spawn(TRAFFIC[t], Npc.Mode.TRAFFIC, corner, out.normalized(), 0.0) != null:
			t += 1
	_door_guards()
	# Las patrullas estacionadas aparecen después (vehicle_spawner corre después
	# que npc_spawner): parejas junto a ellas al final del cuadro.
	_near_parked_cars.call_deferred()


func _patrol_pair(raw: Array, pair: Array) -> void:
	var route := _off_road(raw)
	if route.size() < 2:
		return
	var start: Vector3 = route[0]
	var lead: Node = _spawn(pair[0], Npc.Mode.PATROL, start, Vector3.ZERO, 2.0)
	if lead == null:
		return
	lead.waypoints = route
	var mate: Node = _spawn(pair[1], Npc.Mode.PATROL, (lead as Node3D).global_position + Vector3(1.1, 0, 0), Vector3.ZERO, 2.0)
	if mate:
		mate.partner = lead
		mate.partner_side = -1.0 if (_n % 2 == 0) else 1.0


func _door_guards() -> void:
	var wm = _parent.get("world_manager")
	if wm == null:
		return
	for d in DOORS:
		var b: Node3D = wm.world_root.find_child(d[0], true, false)
		if b == null:
			continue
		var xf := b.global_transform
		var out: Vector3 = (xf.basis * (d[2] as Vector3)).normalized()
		var side := out.cross(Vector3.UP).normalized()
		var door: Vector3 = xf * (d[1] as Vector3)
		for k in 2:
			var p: Vector3 = door + side * (float(d[4]) if k == 0 else -float(d[4]))
			p.y = 0.14
			_spawn(d[3][k], Npc.Mode.GUARD, p, out, 1.0)


func _near_parked_cars() -> void:
	if not is_instance_valid(_parent):
		return
	var cars: Array = _parent.get_tree().get_nodes_in_group("carabineros_parked")
	if cars.is_empty():
		cars = _parent.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with("Carabineros"))
	var pairs := [[11, 0], [2, 7], [5, 9], [4, 1]]
	for i in mini(cars.size(), pairs.size()):
		var t: Transform3D = (cars[i] as Node3D).global_transform
		var side := t.basis.x.normalized() # conductor y puerta a +X
		var fwd := t.basis.z.normalized()
		var base: Vector3 = t.origin + side * 2.0
		base.y = 0.14
		_spawn(pairs[i][0], Npc.Mode.PATROL, base + fwd * 0.6, side, 1.0)
		_spawn(pairs[i][1], Npc.Mode.PATROL, base - fwd * 0.6, side, 1.0)


## Pone un carabinero en `pos` (o lo más cerca libre). Devuelve el nodo o null.
func _spawn(variant: int, mode: int, pos: Vector3, look: Vector3, shift: float) -> Node:
	var spot: Variant = _occ.try_reserve_circle("Carabinero", Vector2(pos.x, pos.z), 0.4, _roads, 0.9, true, shift)
	if spot == null or _roads.is_on_road(spot, 0.4 + 0.6):
		return null
	_n += 1
	var c: CharacterBody3D = Npc.new()
	c.name = "Carabinero%d" % _n
	c.mode = mode
	c.target = _player
	var h: float = HEIGHTS[variant % HEIGHTS.size()]
	c.setup(Model.build({"variant": variant}), h, 0.32 if h < 1.8 else 0.36)
	if look != Vector3.ZERO:
		c.look_dir = look
	_parent.add_child(c)
	var s: Vector2 = spot
	c.global_position = Vector3(s.x, pos.y + 0.05, s.y)
	placed.append(c)
	return c


## Ruta de patrulla fuera de la calzada (contra la red vial al construir): cada
## punto se empuja a la vereda; los que siguen en la calle se descartan.
func _off_road(route: Array) -> Array:
	var out := []
	for p in route:
		var v: Vector3 = p
		var q: Vector2 = _roads.push_off_road(Vector2(v.x, v.z), 1.0)
		if not _roads.is_on_road(q, 0.9):
			out.append(Vector3(q.x, v.y, q.y))
	return out


func _centroid(route: Array) -> Vector3:
	var sum := Vector3.ZERO
	for p in route:
		sum += p
	return sum / maxf(route.size(), 1)


func _dist(route: Array, p: Vector2) -> float:
	var best := INF
	for q in route:
		best = minf(best, Vector2((q as Vector3).x, (q as Vector3).z).distance_to(p))
	return best
