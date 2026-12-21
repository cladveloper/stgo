extends RefCounted
## SpatialOccupancy: registro espacial 2D compartido por todos los sistemas del
## mundo (edificios, semáforos, letreros, luminarias, basureros, paraderos,
## bancas, estatuas, piletas y vegetación) para garantizar CERO superposiciones
## y CERO invasiones en calzadas.

## Círculos ocupados: { "kind": String, "pos": Vector2, "radius": float }
var circles: Array = []
## Rectángulos orientados (edificios/plazas): { "kind": String, "center": Vector2, "half": Vector2, "cos_a": float, "sin_a": float }
var boxes: Array = []
## Huellas poligonales reales (edificios OSM, plazas): { "kind", "poly": PackedVector2Array, "rect": Rect2, "allow_inside": Array }
var polygons: Array = []


func clear() -> void:
	circles.clear()
	boxes.clear()
	polygons.clear()


## Registra una huella poligonal (x, z). Las huellas contiguas (medianeras
## compartidas) no cuentan como superposición mientras el área común sea < 0,5 m².
## `envelope` (opcional): huella + voladizos de fachada (cornisas, balcones);
## la auditoría exige que no entre en otra huella ni sobre la calzada.
func register_polygon(kind: String, poly: PackedVector2Array, allow_inside: Array = [], envelope := PackedVector2Array()) -> void:
	if poly.size() < 3:
		return
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	polygons.append({"kind": kind, "poly": poly, "rect": r, "allow_inside": allow_inside, "envelope": envelope})


## Voladizos (envolvente) de un edificio que entran en la huella de otro,
## con más de `min_area` m² en común.
func find_envelope_overlaps(min_area := 0.5) -> Array:
	var out := []
	for a in polygons:
		var env: PackedVector2Array = a.get("envelope", PackedVector2Array())
		if env.size() < 3:
			continue
		var er := Rect2(env[0], Vector2.ZERO)
		for q in env:
			er = er.expand(q)
		for b in polygons:
			if b == a or not (b.rect as Rect2).intersects(er):
				continue
			var area := 0.0
			for part in Geometry2D.intersect_polygons(env, b.poly):
				area += absf(_area(part))
			if area > min_area:
				out.append({"voladizo": a.kind, "dentro_de": b.kind, "area": snappedf(area, 0.1), "pos": [roundf(er.get_center().x), roundf(er.get_center().y)]})
	return out


## Esquinas de una caja registrada como polígono.
func box_polygon(b: Dictionary) -> PackedVector2Array:
	var h: Vector2 = b.half
	return PackedVector2Array([
		box_local_to_world(b, Vector2(-h.x, -h.y)), box_local_to_world(b, Vector2(h.x, -h.y)),
		box_local_to_world(b, Vector2(h.x, h.y)), box_local_to_world(b, Vector2(-h.x, h.y)),
	])


func is_polygon_occupied(pos: Vector2, margin := 0.5) -> bool:
	for pg in polygons:
		if not (pg.rect as Rect2).grow(margin).has_point(pos):
			continue
		if _dist_to_polygon(pos, pg.poly) < margin:
			return true
	return false


## Distancia firmada a un polígono (< 0 dentro).
func _dist_to_polygon(pos: Vector2, poly: PackedVector2Array) -> float:
	var best := 1e9
	var n := poly.size()
	for i in n:
		var cp := Geometry2D.get_closest_point_to_segment(pos, poly[i], poly[(i + 1) % n])
		best = minf(best, pos.distance_to(cp))
	return -best if Geometry2D.is_point_in_polygon(pos, poly) else best


## `allow_inside`: prefijos de tipos de círculo que pueden estar dentro de la caja
## (p. ej. piletas o árboles de una plaza registrada como volumen).
func register_box(kind: String, center: Vector2, size: Vector2, rot_y_deg := 0.0, allow_inside: Array = []) -> void:
	var rad := deg_to_rad(rot_y_deg)
	boxes.append({
		"kind": kind,
		"center": center,
		"half": size * 0.5,
		"cos_a": cos(rad),
		"sin_a": sin(rad),
		"allow_inside": allow_inside,
	})


## Convierte un punto local de una caja registrada (x, z) a coordenadas de mundo XZ.
func box_local_to_world(b: Dictionary, local: Vector2) -> Vector2:
	var c := float(b.cos_a)
	var s := float(b.sin_a)
	# Inversa de la rotación usada en is_box_occupied.
	return (b.center as Vector2) + Vector2(local.x * c + local.y * s, -local.x * s + local.y * c)


func register_circle(kind: String, pos: Vector2, radius: float) -> void:
	circles.append({
		"kind": kind,
		"pos": pos,
		"radius": radius,
	})


func is_box_occupied(pos: Vector2, margin := 0.5) -> bool:
	for b in boxes:
		var d := pos - (b.center as Vector2)
		# Rotar al espacio local del rectángulo (en plano XZ, rotación Y en Godot).
		var lx := d.x * float(b.cos_a) - d.y * float(b.sin_a)
		var lz := d.x * float(b.sin_a) + d.y * float(b.cos_a)
		var h: Vector2 = b.half
		if absf(lx) < h.x + margin and absf(lz) < h.y + margin:
			return true
	return false


func is_free(pos: Vector2, radius: float, road_system: RefCounted = null, road_margin := 0.9, check_boxes := true) -> bool:
	if road_system != null and road_system.is_on_road(pos, radius + road_margin):
		return false
	if check_boxes and (is_box_occupied(pos, radius + 0.4) or is_polygon_occupied(pos, radius + 0.4)):
		return false
	for c in circles:
		var min_d := radius + float(c.radius)
		if pos.distance_squared_to(c.pos as Vector2) < min_d * min_d:
			return false
	return true


## Intenta ubicar un objeto en `pos` o desplazándolo suavemente en espiral hasta encontrar espacio libre.
func try_reserve_circle(kind: String, pos: Vector2, radius: float, road_system: RefCounted = null, road_margin := 0.9, check_boxes := true, max_shift := 4.0) -> Variant:
	var base := pos
	if road_system != null:
		base = road_system.push_off_road(base, radius + road_margin)
	if is_free(base, radius, road_system, road_margin, check_boxes):
		register_circle(kind, base, radius)
		return base
	if max_shift <= 0.0:
		return null
	for step_r: float in [1.4, 2.6, max_shift]:
		for k in 8:
			var ang := float(k) * TAU / 8.0
			var cand: Vector2 = base + Vector2(cos(ang), sin(ang)) * step_r
			if road_system != null:
				cand = road_system.push_off_road(cand, radius + road_margin)
			if is_free(cand, radius, road_system, road_margin, check_boxes):
				register_circle(kind, cand, radius)
				return cand
	return null


## Verifica si existen pares de círculos superpuestos (para auditoría en validate_world_precision.gd).
func find_overlaps(tolerance := 0.05) -> Array:
	var overlaps := []
	var n := circles.size()
	for i in n:
		var a: Dictionary = circles[i]
		for j in range(i + 1, n):
			var b: Dictionary = circles[j]
			var min_d := float(a.radius) + float(b.radius) - tolerance
			var d := (a.pos as Vector2).distance_to(b.pos as Vector2)
			if d < min_d:
				overlaps.append({
					"a": a.kind,
					"b": b.kind,
					"dist": snappedf(d, 0.01),
					"min_d": snappedf(min_d, 0.01),
					"pos": [roundf((a.pos as Vector2).x), roundf((a.pos as Vector2).y)],
				})
	return overlaps


## Pares de cajas orientadas (edificios, plazas, espejos de agua) que se cruzan
## (teorema del eje separador en 2D). `tolerance` permite contacto exacto.
func find_box_overlaps(tolerance := 0.05) -> Array:
	var out := []
	var n := boxes.size()
	for i in n:
		for j in range(i + 1, n):
			var a: Dictionary = boxes[i]
			var b: Dictionary = boxes[j]
			if _obb_overlap(a, b, tolerance):
				out.append({"a": a.kind, "b": b.kind, "pos": [roundf((a.center as Vector2).x), roundf((a.center as Vector2).y)]})
	return out


## Pares de huellas poligonales (o polígono contra caja) que se superponen
## con más de `min_area` m² en común.
func find_polygon_overlaps(min_area := 0.5) -> Array:
	var out := []
	var shapes := []
	for pg in polygons:
		shapes.append({"kind": pg.kind, "poly": pg.poly, "rect": pg.rect, "allow_inside": pg.allow_inside})
	# Círculos grandes (hitos como la Torre Entel) como polígonos de 16 lados.
	for c in circles:
		if float(c.radius) < 3.0:
			continue
		var cp := PackedVector2Array()
		for i in 16:
			var ang := TAU * float(i) / 16.0
			cp.append((c.pos as Vector2) + Vector2(cos(ang), sin(ang)) * float(c.radius))
		shapes.append({"kind": c.kind, "poly": cp, "rect": Rect2(c.pos, Vector2.ZERO).grow(float(c.radius)), "is_circle": true})
	for b in boxes:
		var bp := box_polygon(b)
		var r := Rect2(bp[0], Vector2.ZERO)
		for p in bp:
			r = r.expand(p)
		shapes.append({"kind": b.kind, "poly": bp, "rect": r, "is_box": true})
	var n := shapes.size()
	for i in n:
		for j in range(i + 1, n):
			var a: Dictionary = shapes[i]
			var b: Dictionary = shapes[j]
			if a.has("is_box") and b.has("is_box"):
				continue  # ya cubierto por find_box_overlaps
			# Un hito circular admitido dentro de una huella (mástil en su óvalo).
			if a.has("is_circle") and _allowed(str(a.kind), b.get("allow_inside", [])):
				continue
			if b.has("is_circle") and _allowed(str(b.kind), a.get("allow_inside", [])):
				continue
			if not (a.rect as Rect2).intersects(b.rect):
				continue
			var area := 0.0
			for part in Geometry2D.intersect_polygons(a.poly, b.poly):
				area += absf(_area(part))
			if area > min_area:
				var c := (a.rect as Rect2).get_center()
				out.append({"a": a.kind, "b": b.kind, "area": snappedf(area, 0.1), "pos": [roundf(c.x), roundf(c.y)]})
	return out


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	var n := poly.size()
	for i in n:
		a += poly[i].x * poly[(i + 1) % n].y - poly[(i + 1) % n].x * poly[i].y
	return a * 0.5


## Círculos (objetos) cuyo centro cae dentro de una caja o huella que no los admite.
func find_circle_box_overlaps(tolerance := 0.05) -> Array:
	var out := []
	for c in circles:
		for pg in polygons:
			if _allowed(c.kind, pg.allow_inside):
				continue
			if (pg.rect as Rect2).has_point(c.pos) and _dist_to_polygon(c.pos, pg.poly) < -tolerance:
				out.append({"objeto": c.kind, "volumen": pg.kind, "pos": [roundf((c.pos as Vector2).x), roundf((c.pos as Vector2).y)]})
		for b in boxes:
			var allowed := false
			for pre in b.allow_inside:
				if str(c.kind).begins_with(str(pre)):
					allowed = true
					break
			if allowed:
				continue
			var d := (c.pos as Vector2) - (b.center as Vector2)
			var lx := d.x * float(b.cos_a) - d.y * float(b.sin_a)
			var lz := d.x * float(b.sin_a) + d.y * float(b.cos_a)
			var h: Vector2 = b.half
			if absf(lx) < h.x - tolerance and absf(lz) < h.y - tolerance:
				out.append({"objeto": c.kind, "volumen": b.kind, "pos": [roundf((c.pos as Vector2).x), roundf((c.pos as Vector2).y)]})
	return out


func _allowed(kind: String, prefixes: Array) -> bool:
	for pre in prefixes:
		if kind.begins_with(str(pre)):
			return true
	return false


func _box_axes(b: Dictionary) -> Array:
	var c := float(b.cos_a)
	var s := float(b.sin_a)
	return [Vector2(c, -s), Vector2(s, c)]


func _obb_overlap(a: Dictionary, b: Dictionary, tolerance: float) -> bool:
	var axes := _box_axes(a) + _box_axes(b)
	var ca: Vector2 = a.center
	var cb: Vector2 = b.center
	var aa := _box_axes(a)
	var ba := _box_axes(b)
	var ha: Vector2 = a.half
	var hb: Vector2 = b.half
	for ax: Vector2 in axes:
		var ra := absf(ax.dot(aa[0])) * ha.x + absf(ax.dot(aa[1])) * ha.y
		var rb := absf(ax.dot(ba[0])) * hb.x + absf(ax.dot(ba[1])) * hb.y
		if absf(ax.dot(cb - ca)) >= ra + rb - tolerance:
			return false
	return true
