extends RefCounted
## PedestrianNavigationSystem: construye rutas peatonales reales sobre las
## veredas de las manzanas y los paseos peatonales (Ahumada, Estado, Bandera,
## Huérfanos) para que los NPC caminen por zonas peatonales y crucen en esquinas.

var sidewalk_routes: Array = []
var paseo_routes: Array = []
var alley_corners: Array = []


func build(blocks: Array, road_system: RefCounted, importer: RefCounted) -> void:
	sidewalk_routes.clear()
	paseo_routes.clear()
	alley_corners.clear()

	# Rutas de vereda alrededor de manzanas dentro del sector.
	for blk in blocks:
		var lot: Array = blk.get("lot_polygon", [])
		var center_arr: Array = blk.get("center", [0.0, 0.0])
		if lot.size() < 3:
			continue
		var c := Vector2(float(center_arr[0]), float(center_arr[1]))
		var c3 := Vector3(c.x, 0.14, c.y)
		if not importer.is_inside_sector(c3, -10.0):
			continue

		var route: Array = []
		for p in lot:
			var pv := Vector2(float(p[0]), float(p[1]))
			# Desplazar 1.4 m hacia afuera del lote (sobre la vereda, lejos de la calzada).
			var out_dir := (pv - c).normalized()
			var wp := pv + out_dir * 1.4
			route.append(Vector3(wp.x, 0.14, wp.y))
		if route.size() >= 3:
			sidewalk_routes.append(route)
			alley_corners.append(route[0])

	# Rutas por paseos peatonales reales (Ahumada, Huérfanos, Estado, Bandera).
	for seg in road_system.pedestrian_segments:
		if seg.highway != "pedestrian":
			continue
		var pts: PackedVector2Array = seg.points
		if pts.size() < 2:
			continue
		var pr: Array = []
		for p in pts:
			var v := Vector3(p.x, 0.14, p.y)
			if importer.is_inside_sector(v, 0.0):
				pr.append(v)
		if pr.size() >= 2:
			paseo_routes.append(pr)


func get_all_walk_routes() -> Array:
	var all: Array = []
	all.append_array(paseo_routes)
	all.append_array(sidewalk_routes)
	return all
