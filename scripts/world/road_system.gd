extends RefCounted
## RoadSystem: grafo vial en memoria con metadatos reales de cada segmento
## (nombre, clasificación, ancho, sentido único, pistas, velocidad máxima,
## intersecciones conectadas) y consultas espaciales para tráfico y señalética.

## Distancia mínima entre el eje de una pista y la solera (medio ancho de un bus
## más holgura) y desplazamiento mínimo para que dos pistas opuestas no se topen.
const LANE_EDGE_CLEARANCE := 1.5
const MIN_TWO_WAY_OFFSET := 1.4

var segments: Array = []
var driveable_segments: Array = []
var pedestrian_segments: Array = []
## Mapa de nodo OSM (int) -> Array de índices en `segments` que tocan ese nodo.
var node_to_segments: Dictionary = {}
## Mapa de nombre de calle -> Array de segmentos.
var by_name: Dictionary = {}


func build_from_osm(osm_roads: Array) -> void:
	segments.clear()
	driveable_segments.clear()
	pedestrian_segments.clear()
	node_to_segments.clear()
	by_name.clear()

	var seg_id := 0
	for r in osm_roads:
		var raw_pts: Array = r.get("points", [])
		var raw_nids: Array = r.get("node_ids", [])
		if raw_pts.size() < 2:
			continue
		var pts := PackedVector2Array()
		for p in raw_pts:
			pts.append(Vector2(float(p[0]), float(p[1])))

		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		if length < 1.0:
			continue

		var dir := (pts[pts.size() - 1] - pts[0]).normalized()
		var seg := {
			"id": seg_id,
			"osm_id": int(r.get("osm_id", 0)),
			"name": str(r.get("name", "")),
			"highway": str(r.get("highway", "unclassified")),
			"oneway": int(r.get("oneway", 0)),
			"lanes": int(r.get("lanes", 2)),
			"width": float(r.get("width", 7.0)),
			"maxspeed": int(r.get("maxspeed", 40)),
			"surface": str(r.get("surface", "asphalt")),
			"is_pedestrian": bool(r.get("is_pedestrian", false)),
			"is_driveable": bool(r.get("is_driveable", false)),
			"bus_only": bool(r.get("bus_only", false)),
			"points": pts,
			"node_ids": raw_nids,
			"length": length,
			"dir_2d": dir,
		}
		segments.append(seg)
		if seg.is_driveable:
			driveable_segments.append(seg)
		elif seg.is_pedestrian:
			pedestrian_segments.append(seg)

		if not seg.name.is_empty():
			if not by_name.has(seg.name):
				by_name[seg.name] = []
			by_name[seg.name].append(seg)

		for nid in raw_nids:
			var k := int(nid)
			if not node_to_segments.has(k):
				node_to_segments[k] = []
			node_to_segments[k].append(seg_id)

		seg_id += 1

	# Podar tramos desconectados aislados (p. ej. accesos subterráneos en el borde)
	# para garantizar una única red vial conexa.
	var conn := analyze_connectivity()
	if conn.components > 1 and not conn.isolated.is_empty():
		var bad_ids: Dictionary = {}
		for comp in conn.isolated:
			for sid in comp:
				bad_ids[sid] = true
		var filtered: Array = []
		for s in driveable_segments:
			if not bad_ids.has(s.id):
				filtered.append(s)
		driveable_segments = filtered


## Devuelve los puntos de una pista específica (lane_idx desde la derecha)
## desplazados lateralmente respecto al eje de la calzada.
func get_lane_centerline(seg: Dictionary, forward: bool) -> PackedVector3Array:
	var pts: PackedVector2Array = seg.points
	var out := PackedVector3Array()
	var width: float = seg.width
	var oneway: int = seg.oneway
	# En Chile se conduce por la derecha: desplazamiento hacia la derecha del sentido de marcha.
	var offset := 0.0
	if oneway == 0:
		offset = clampf(width * 0.25, 1.5, 2.8)
	elif seg.lanes >= 2:
		offset = clampf(width * 0.16, 0.0, 1.6)
	# La pista debe caber dentro de la calzada: el eje de la pista queda a no
	# menos de LANE_EDGE_CLEARANCE de la solera. En calles demasiado angostas
	# para dos pistas (vías de servicio de 4,2 m) hay una sola pista, al eje.
	var max_offset := width * 0.5 - LANE_EDGE_CLEARANCE
	if oneway == 0 and max_offset < MIN_TWO_WAY_OFFSET:
		offset = 0.0
	else:
		offset = clampf(offset, 0.0, maxf(max_offset, 0.0))

	var ordered: Array = []
	if forward:
		for p in pts:
			ordered.append(p)
	else:
		for i in range(pts.size() - 1, -1, -1):
			ordered.append(pts[i])

	for i in ordered.size():
		var p: Vector2 = ordered[i]
		var tangent: Vector2
		if i == 0:
			tangent = (ordered[1] - ordered[0]).normalized()
		elif i == ordered.size() - 1:
			tangent = (ordered[i] - ordered[i - 1]).normalized()
		else:
			tangent = (ordered[i + 1] - ordered[i - 1]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector2(1, 0)
		# Normal derecha en plano (x, z) cuando +Z es Sur y +X es Este: (-tangent.y, tangent.x)
		var right := Vector2(-tangent.y, tangent.x)
		var wp := p + right * offset
		out.append(Vector3(wp.x, 0.05, wp.y))
	return out


## Ancho de calzada del tramo (m), de solera a solera. Es el mismo valor de
## `seg.width`; el tráfico lo usa para no entrar a calles angostas.
func get_carriageway_width(seg: Dictionary) -> float:
	return float(seg.get("width", 0.0))


## Verdadero si en el tramo caben dos pistas de sentido contrario.
func fits_two_way_lanes(seg: Dictionary) -> bool:
	return float(seg.get("width", 0.0)) * 0.5 - LANE_EDGE_CLEARANCE >= MIN_TWO_WAY_OFFSET


## Busca el segmento vehicular más cercano a una posición 3D.
func nearest_driveable(pos: Vector3, max_dist := 30.0) -> Dictionary:
	var p2 := Vector2(pos.x, pos.z)
	var best_d := max_dist
	var best: Dictionary = {}
	for seg in driveable_segments:
		var pts: PackedVector2Array = seg.points
		for i in pts.size() - 1:
			var cp := Geometry2D.get_closest_point_to_segment(p2, pts[i], pts[i + 1])
			var d := p2.distance_to(cp)
			if d < best_d:
				best_d = d
				best = seg
	return best


## Devuelve la distancia firmada al borde de la calzada vehicular más cercana
## (< 0 significa dentro de la calzada).
func signed_distance_to_road(p2: Vector2) -> float:
	var best := 1e9
	for seg in driveable_segments:
		var pts: PackedVector2Array = seg.points
		var half_w := float(seg.width) * 0.5
		for i in pts.size() - 1:
			var cp := Geometry2D.get_closest_point_to_segment(p2, pts[i], pts[i + 1])
			var d := p2.distance_to(cp) - half_w
			if d < best:
				best = d
	return best


func is_on_road(p2: Vector2, margin := 0.0) -> bool:
	return signed_distance_to_road(p2) < margin


## Empuja un punto 2D fuera de cualquier calzada vehicular hacia la vereda.
func push_off_road(p2: Vector2, safe_margin := 1.1) -> Vector2:
	var cur := p2
	for _iter in 3:
		var worst_pen := 0.0
		var push_vec := Vector2.ZERO
		for seg in driveable_segments:
			var pts: PackedVector2Array = seg.points
			var limit := float(seg.width) * 0.5 + safe_margin
			for i in pts.size() - 1:
				var cp := Geometry2D.get_closest_point_to_segment(cur, pts[i], pts[i + 1])
				var diff := cur - cp
				var d := diff.length()
				if d < limit:
					var pen := limit - d
					if pen > worst_pen:
						worst_pen = pen
						if d > 0.01:
							push_vec = (diff / d) * pen
						else:
							var dir := (pts[i + 1] - pts[i]).normalized()
							push_vec = Vector2(-dir.y, dir.x) * pen
		if worst_pen <= 0.0:
			break
		cur += push_vec
	return cur


## Verifica la conectividad de la red vehicular (componentes conexas por nodos OSM).
func analyze_connectivity() -> Dictionary:
	var adj: Dictionary = {}
	for seg in driveable_segments:
		adj[seg.id] = []
	for nid in node_to_segments:
		var list: Array = node_to_segments[nid]
		for a in list:
			if not adj.has(a):
				continue
			for b in list:
				if a != b and adj.has(b) and not adj[a].has(b):
					adj[a].append(b)

	var visited: Dictionary = {}
	var components: Array = []
	for seg in driveable_segments:
		if visited.has(seg.id):
			continue
		var comp: Array = []
		var q: Array = [seg.id]
		visited[seg.id] = true
		while not q.is_empty():
			var u: int = q.pop_front()
			comp.append(u)
			for v in adj.get(u, []):
				if not visited.has(v):
					visited[v] = true
					q.append(v)
		components.append(comp)
	components.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return {
		"total_driveable": driveable_segments.size(),
		"components": components.size(),
		"largest": components[0].size() if not components.is_empty() else 0,
		"isolated": components.slice(1),
	}
