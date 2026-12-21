extends RefCounted
## RoadNetworkGenerator: genera la geometría 3D optimizada (mallas agrupadas por
## material) de las calles reales de Santiago Centro: asfalto grafito, líneas de
## borde, pistas discontinuas, doble línea amarilla, pistas SOLO BUS, achurados
## diagonales en avenidas anchas, líneas de detención, flechas y pasos de cebra.

const LP := preload("res://scripts/lowpoly.gd")

const COL_BASE_GROUND := Color("5b5f65")
const COL_ASPHALT := Color("2a2d33")
const COL_ASPHALT_PRIMARY := Color("23262c")
const COL_STONE_ROAD := Color("8d8a84")
## Granito gris santiaguino (nunca arena): paseos y veredas comparten tono.
const COL_PEDESTRIAN_PASEO := Color("b4b0a8")
const COL_PASEO_TRIM := Color("9c9890")
const COL_CURB := Color("827f79")
const COL_CURB_YELLOW := Color("e2b629")
const COL_MARKING_WHITE := Color("e8e6de")
const COL_MARKING_YELLOW := Color("eab938")

## Jerarquía de alturas del suelo (m). Ninguna superficie se apila sobre otra de
## su misma capa: el suelo es una partición plana calculada por
## tools/osm/fetch_santiago_centro.py (`surfaces` y `blocks[].ground`).
const Y_ASPHALT := 0.02
const Y_MARKING := 0.034
const Y_MARKING_YELLOW := 0.038
const Y_PASEO := 0.14
const Y_PAVEMENT_DESIGN := 0.145

## Huecos rectangulares del plano base y de su colisión (pozos, subterráneos):
## {center: Vector2 (x, z), size: Vector2, rot_deg: float, depth: float}.
## Por defecto, los 2 pozos de acceso del CCLM (Plaza de la Ciudadanía); quien
## construya el mundo puede reemplazar `ground_holes` antes de llamar a build().
const DEFAULT_GROUND_HOLES := [
	{"center": Vector2(-81.9, 326.3), "size": Vector2(8.2, 12.4), "rot_deg": 7.59, "depth": 4.2},
	{"center": Vector2(-0.2, 315.9), "size": Vector2(8.2, 12.8), "rot_deg": 7.59, "depth": 4.2},
]

var ground_holes: Array = DEFAULT_GROUND_HOLES

## Muros límite del área jugable: márgenes desde los límites del sector (m),
## corrimiento al sur y espesor de la colisión. No mover sin cambiar también
## PLAY_LIMIT_* en tools/osm/fetch_santiago_centro.py (donde termina el suelo).
const LIMIT_MARGIN_X := 90.0
const LIMIT_MARGIN_Z := 140.0
const LIMIT_OFFSET_Z := 25.0
const LIMIT_WALL_THICKNESS := 2.0
## Barrera de hormigón del perímetro (módulos tipo defensa de obra).
const COL_BARRIER := Color("a39f97")
const BARRIER_MODULE := 3.6
const BARRIER_JOINT := 0.12
const BARRIER_BASE := 0.55
const BARRIER_HEIGHT := 0.85


func build(parent: Node3D, road_system: RefCounted, importer: RefCounted) -> void:
	var root := Node3D.new()
	root.name = "RoadNetwork"
	parent.add_child(root)

	_build_base_ground(root, importer.bounds_local)
	_build_boundary_barrier(root, importer.bounds_local, road_system)

	var surfaces: Dictionary = importer.raw_data.get("surfaces", {})
	if surfaces.is_empty():
		push_error("[RoadNetworkGenerator] data/osm/santiago_centro.json no trae `surfaces`: regenerar con tools/osm/fetch_santiago_centro.py. Se dibujan cintas simples.")
		_build_legacy(root, road_system, importer)
		return

	var st_asphalt := _new_st()
	add_indexed(st_asphalt, surfaces.get("asphalt", {}), Y_ASPHALT)
	_commit_mesh(root, "AsphaltRoads", st_asphalt, LP.mat(COL_ASPHALT, 0.04, 0.94))
	# Calzadas de adoquín (surface=sett/paving_stones en OSM, p. ej. calle Plaza
	# de Armas y Moneda frente al palacio): piedra gris, mismo nivel que el asfalto.
	var st_stone := _new_st()
	add_indexed(st_stone, surfaces.get("stone_roads", {}), Y_ASPHALT)
	_commit_mesh(root, "StoneCarriageways", st_stone, LP.mat(COL_STONE_ROAD, 0.05, 0.6))

	# Paseos peatonales, bandejones (Alameda) y veredas fuera de las manzanas:
	# plataformas a 0.14 con solera, nunca sobre la calzada.
	var st_curb_top := _new_st()
	var st_curb_top_yellow := _new_st()
	var st_curb := _new_st()
	var st_curb_yellow := _new_st()
	var col_faces := PackedVector3Array()
	for entry in [["paseos", "PedestrianPaseos"], ["medians", "MedianPlatforms"], ["outer_sidewalks", "OuterSidewalks"]]:
		var layer: Dictionary = surfaces.get(entry[0], {})
		var st_top := _new_st()
		add_indexed(st_top, layer.get("top", {}), Y_PASEO, col_faces, ground_holes)
		_commit_mesh(root, entry[1], st_top, LP.mat(COL_PEDESTRIAN_PASEO, 0.07, 0.92))
		# El tope de la solera va en la capa de diseños de pavimento (0.145): así
		# dos superficies de distinto color nunca comparten borde al mismo nivel.
		add_indexed(st_curb_top, layer.get("curb_top", {}), Y_PAVEMENT_DESIGN, col_faces)
		add_indexed(st_curb_top_yellow, layer.get("curb_top_yellow", {}), Y_PAVEMENT_DESIGN, col_faces)
		add_curb_faces(st_curb, layer.get("curb_faces", []), Y_PAVEMENT_DESIGN)
		add_curb_faces(st_curb_yellow, layer.get("curb_faces_yellow", []), Y_PAVEMENT_DESIGN)
	_commit_mesh(root, "GroundCurbTops", st_curb_top, LP.mat(COL_CURB, 0.08, 0.95))
	_commit_mesh(root, "GroundCurbTopsYellow", st_curb_top_yellow, LP.mat(COL_CURB_YELLOW, 0.05, 0.85))
	_commit_mesh(root, "GroundCurbFaces", st_curb, LP.mat(COL_CURB, 0.08, 0.95))
	_commit_mesh(root, "GroundCurbFacesYellow", st_curb_yellow, LP.mat(COL_CURB_YELLOW, 0.05, 0.85))

	var st_band := _new_st()
	add_indexed(st_band, surfaces.get("paseo_bands", {}), Y_PAVEMENT_DESIGN)
	_commit_mesh(root, "PaseoCenterBands", st_band, LP.mat(COL_PASEO_TRIM, 0.06, 0.9))

	var marks: Dictionary = surfaces.get("markings", {})
	var st_white := _new_st()
	add_lines(st_white, marks.get("white_lines", []), Y_MARKING)
	var wt: Array = marks.get("white_tris", [])
	var k := 0
	while k + 5 < wt.size():
		tri_up(st_white, Vector3(float(wt[k]), Y_MARKING, float(wt[k + 1])),
				Vector3(float(wt[k + 2]), Y_MARKING, float(wt[k + 3])),
				Vector3(float(wt[k + 4]), Y_MARKING, float(wt[k + 5])))
		k += 6
	_commit_mesh(root, "MarkingsWhite", st_white, LP.mat(COL_MARKING_WHITE, 0.04, 0.85))
	var st_yellow := _new_st()
	add_lines(st_yellow, marks.get("yellow_lines", []), Y_MARKING_YELLOW)
	_commit_mesh(root, "MarkingsYellow", st_yellow, LP.mat(COL_MARKING_YELLOW, 0.04, 0.85))

	add_collision(root, "GroundPlatformCollisions", col_faces)


# --- Utilidades compartidas con IntersectionSystem, SidewalkSystem y UrbanBlockSystem ---

static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Triángulo horizontal visible desde arriba. Godot toma como cara frontal el
## orden horario visto desde el frente: se elige según el giro real de los
## vértices, así nunca queda una cara descartada por cull_back.
static func tri_up(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var flip := (b - a).cross(c - a).y > 0.0
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.add_vertex(c if flip else b)
	st.add_vertex(b if flip else c)


## Malla indexada {v: [x, z, …], i: [a, b, c, …]} como caras horizontales a la
## altura y. Si se pasa `faces`, agrega los mismos triángulos para colisión.
## Con `holes` (misma lista que `ground_holes`), la malla y la colisión se
## recortan en esos huecos: nada queda flotando sobre un pozo.
static func add_indexed(st: SurfaceTool, mesh: Dictionary, y: float, faces = null, holes: Array = []) -> void:
	var v: Array = mesh.get("v", [])
	var idx: Array = mesh.get("i", [])
	var hole_polys: Array = []
	var hole_rects: Array = []
	for h in holes:
		var hp := _hole_polygon(h)
		var hr := Rect2(hp[0], Vector2.ZERO)
		for p in hp:
			hr = hr.expand(p)
		hole_polys.append(hp)
		hole_rects.append(hr)
	var k := 0
	while k + 2 < idx.size():
		var ia := int(idx[k]) * 2
		var ib := int(idx[k + 1]) * 2
		var ic := int(idx[k + 2]) * 2
		var a := Vector3(float(v[ia]), y, float(v[ia + 1]))
		var b := Vector3(float(v[ib]), y, float(v[ib + 1]))
		var c := Vector3(float(v[ic]), y, float(v[ic + 1]))
		if not hole_polys.is_empty():
			var tr := Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).expand(Vector2(c.x, c.z))
			var touched: Array = []
			for hi in hole_polys.size():
				if tr.intersects(hole_rects[hi]):
					touched.append(hole_polys[hi])
			if not touched.is_empty():
				var cut := _tri_minus_holes(Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), touched)
				for j in range(0, cut.size() - 2, 3):
					var p0 := Vector3(cut[j].x, y, cut[j].y)
					var p1 := Vector3(cut[j + 1].x, y, cut[j + 1].y)
					var p2 := Vector3(cut[j + 2].x, y, cut[j + 2].y)
					var cy := (p1 - p0).cross(p2 - p0).y
					tri_up(st, p0, p1, p2)
					if faces != null and absf(cy) > 0.00001:
						faces.append(p0)
						faces.append(p2 if cy > 0.0 else p1)
						faces.append(p1 if cy > 0.0 else p2)
				k += 3
				continue
		var cross_y := (b - a).cross(c - a).y
		tri_up(st, a, b, c)
		if faces != null and absf(cross_y) > 0.00001:
			var flip := cross_y > 0.0
			faces.append(a)
			faces.append(c if flip else b)
			faces.append(b if flip else c)
		k += 3


## Trazos [x0, z0, x1, z1, ancho, …] como cintas horizontales a la altura y.
## `stride` 4 usa el ancho fijo `width`.
static func add_lines(st: SurfaceTool, flat: Array, y: float, stride := 5, width := 0.1) -> void:
	var k := 0
	while k + stride - 1 < flat.size():
		var a := Vector2(float(flat[k]), float(flat[k + 1]))
		var b := Vector2(float(flat[k + 2]), float(flat[k + 3]))
		var w := float(flat[k + 4]) if stride >= 5 else width
		k += stride
		var d := b - a
		if d.length_squared() < 0.0004:
			continue
		var n := Vector2(-d.y, d.x).normalized() * (w * 0.5)
		var v0 := Vector3(a.x - n.x, y, a.y - n.y)
		var v1 := Vector3(a.x + n.x, y, a.y + n.y)
		var v2 := Vector3(b.x + n.x, y, b.y + n.y)
		var v3 := Vector3(b.x - n.x, y, b.y - n.y)
		tri_up(st, v0, v1, v2)
		tri_up(st, v0, v2, v3)


## Caras verticales de solera para aristas [x0, z0, x1, z1, …]; el exterior
## queda a la derecha de cada arista (dz, −dx), desde el suelo base hasta y_top.
static func add_curb_faces(st: SurfaceTool, flat: Array, y_top: float, y_bottom := 0.0) -> void:
	var k := 0
	while k + 3 < flat.size():
		var a := Vector2(float(flat[k]), float(flat[k + 1]))
		var b := Vector2(float(flat[k + 2]), float(flat[k + 3]))
		k += 4
		var d := b - a
		if d.length_squared() < 0.000001:
			continue
		var n := Vector3(d.y, 0.0, -d.x).normalized()
		var v0 := Vector3(a.x, y_bottom, a.y)
		var v1 := Vector3(b.x, y_bottom, b.y)
		var v2 := Vector3(b.x, y_top, b.y)
		var v3 := Vector3(a.x, y_top, a.y)
		# La cara visible mira hacia −(v1−v0)×(v2−v0): se ordena para que mire hacia n.
		var flip := (v1 - v0).cross(v2 - v0).dot(n) > 0.0
		st.set_normal(n)
		st.add_vertex(v0)
		st.add_vertex(v2 if flip else v1)
		st.add_vertex(v1 if flip else v2)
		st.set_normal(n)
		st.add_vertex(v0)
		st.add_vertex(v3 if flip else v2)
		st.add_vertex(v2 if flip else v3)


static func add_collision(parent: Node3D, node_name: String, faces: PackedVector3Array) -> void:
	if faces.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = node_name
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


# --- Plano base ---------------------------------------------------------------

static func _hole_polygon(hole: Dictionary, grow := 0.0) -> PackedVector2Array:
	var c: Vector2 = hole.get("center", Vector2.ZERO)
	var size: Vector2 = hole.get("size", Vector2.ONE)
	var r := deg_to_rad(float(hole.get("rot_deg", 0.0)))
	# Mismo convenio que rotation_degrees.y de Godot visto en planta (x, z).
	var u := Vector2(cos(r), -sin(r)) * (size.x * 0.5 + grow)
	var v := Vector2(sin(r), cos(r)) * (size.y * 0.5 + grow)
	return PackedVector2Array([c - u - v, c + u - v, c + u + v, c - u + v])


## Triángulos (x, z) de un triángulo menos los huecos (polígonos convexos). Cada
## trozo se parte por la vertical que pasa por el centro del hueco, así el
## recorte nunca deja un agujero interior imposible de triangular.
static func _tri_minus_holes(a: Vector2, b: Vector2, c: Vector2, hole_polys: Array) -> PackedVector2Array:
	var pieces: Array = [PackedVector2Array([a, b, c])]
	for hp: PackedVector2Array in hole_polys:
		var cx := 0.0
		for p in hp:
			cx += p.x / float(hp.size())
		var next: Array = []
		for piece: PackedVector2Array in pieces:
			var r := Rect2(piece[0], Vector2.ZERO)
			for p in piece:
				r = r.expand(p)
			r = r.grow(1.0)
			for half: Rect2 in [Rect2(r.position.x, r.position.y, cx - r.position.x, r.size.y), Rect2(cx, r.position.y, r.end.x - cx, r.size.y)]:
				if half.size.x <= 0.001:
					continue
				var hpoly := PackedVector2Array([half.position, Vector2(half.end.x, half.position.y), half.end, Vector2(half.position.x, half.end.y)])
				for part in Geometry2D.intersect_polygons(piece, hpoly):
					for q in Geometry2D.clip_polygons(part, hp):
						if not Geometry2D.is_polygon_clockwise(q):
							next.append(q)
		pieces = next
	var out := PackedVector2Array()
	for piece: PackedVector2Array in pieces:
		var tri_idx := Geometry2D.triangulate_polygon(piece)
		for j in tri_idx:
			out.append(piece[j])
	return out


## Triángulos (x, z) de un rectángulo menos los huecos. El rectángulo se corta
## en franjas que pasan por el centro de cada hueco, así cada trozo es un
## polígono simple (sin agujeros) que Geometry2D puede triangular.
static func _rect_minus_holes(rect: Rect2, holes: Array) -> PackedVector2Array:
	var cuts: Array = [rect.position.x, rect.end.x]
	for h in holes:
		var cx: float = (h.get("center", Vector2.ZERO) as Vector2).x
		if cx > rect.position.x + 0.01 and cx < rect.end.x - 0.01:
			cuts.append(cx)
	cuts.sort()
	var out := PackedVector2Array()
	for i in cuts.size() - 1:
		var x0: float = cuts[i]
		var x1: float = cuts[i + 1]
		if x1 - x0 < 0.01:
			continue
		var pieces: Array = [PackedVector2Array([Vector2(x0, rect.position.y), Vector2(x1, rect.position.y),
				Vector2(x1, rect.end.y), Vector2(x0, rect.end.y)])]
		for h in holes:
			var hp := _hole_polygon(h)
			var next: Array = []
			for piece in pieces:
				for q in Geometry2D.clip_polygons(piece, hp):
					if Geometry2D.is_polygon_clockwise(q):
						push_warning("[RoadNetworkGenerator] hueco del plano base sin cortar (queda tapado).")
					else:
						next.append(q)
			pieces = next
		for piece: PackedVector2Array in pieces:
			var idx := Geometry2D.triangulate_polygon(piece)
			for j in idx:
				out.append(piece[j])
	return out


func _build_base_ground(root: Node3D, bounds: Dictionary) -> void:
	var wx := float(bounds.get("west_x", -440.0))
	var ex := float(bounds.get("east_x", 480.0))
	var nz := float(bounds.get("north_z", -490.0))
	var sz := float(bounds.get("south_z", 425.0))
	var cx := (wx + ex) * 0.5
	var cz := (nz + sz) * 0.5
	var w := (ex - wx) + 460.0
	var d := (sz - nz) + 460.0
	var full := Rect2(cx - w * 0.5, cz - d * 0.5, w, d)

	# Zona de huecos: el rectángulo que los contiene, con malla y colisión
	# recortadas; el resto del plano son cajas sólidas como siempre.
	var holes: Array = []
	var patch := Rect2()
	for h in ground_holes:
		var hp := _hole_polygon(h, 2.0)
		var inside := true
		for p in hp:
			inside = inside and full.has_point(p)
		if not inside:
			continue
		for p in hp:
			patch = Rect2(p, Vector2.ZERO) if holes.is_empty() and p == hp[0] else patch.expand(p)
		holes.append(h)

	var st := _new_st()
	if holes.is_empty():
		var tris := _rect_minus_holes(full, [])
		for i in range(0, tris.size() - 2, 3):
			tri_up(st, Vector3(tris[i].x, 0.0, tris[i].y), Vector3(tris[i + 1].x, 0.0, tris[i + 1].y), Vector3(tris[i + 2].x, 0.0, tris[i + 2].y))
		LP.solid_box(root, Vector3(w, 2.0, d), Vector3(cx, -1.0, cz))
	else:
		# Cuatro placas alrededor de la zona de huecos (oeste, este, norte, sur).
		var plates: Array = [
			Rect2(full.position.x, full.position.y, patch.position.x - full.position.x, full.size.y),
			Rect2(patch.end.x, full.position.y, full.end.x - patch.end.x, full.size.y),
			Rect2(patch.position.x, full.position.y, patch.size.x, patch.position.y - full.position.y),
			Rect2(patch.position.x, patch.end.y, patch.size.x, full.end.y - patch.end.y),
		]
		for r: Rect2 in plates:
			var tris := _rect_minus_holes(r, [])
			for i in range(0, tris.size() - 2, 3):
				tri_up(st, Vector3(tris[i].x, 0.0, tris[i].y), Vector3(tris[i + 1].x, 0.0, tris[i + 1].y), Vector3(tris[i + 2].x, 0.0, tris[i + 2].y))
			LP.solid_box(root, Vector3(r.size.x, 2.0, r.size.y), Vector3(r.get_center().x, -1.0, r.get_center().y))
		var faces := PackedVector3Array()
		var ptris := _rect_minus_holes(patch, holes)
		for i in range(0, ptris.size() - 2, 3):
			var a := Vector3(ptris[i].x, 0.0, ptris[i].y)
			var b := Vector3(ptris[i + 1].x, 0.0, ptris[i + 1].y)
			var c := Vector3(ptris[i + 2].x, 0.0, ptris[i + 2].y)
			tri_up(st, a, b, c)
			faces.append(a)
			faces.append(b)
			faces.append(c)
		add_collision(root, "BaseGroundHolePatch", faces)
	_commit_mesh(root, "BaseGround", st, LP.mat(COL_BASE_GROUND, 0.05, 0.98))

	# Límites invisibles del sector (incluyendo margen sur para U. de Chile, Torre Entel y Bandera Bicentenario).
	# Su remate visible es _build_boundary_barrier; el dibujo del suelo termina ahí
	# (tools/osm/fetch_santiago_centro.py usa los mismos márgenes: PLAY_LIMIT_*).
	var lim := play_limit_rect(bounds)
	var lc := lim.get_center()
	for s in [-1.0, 1.0]:
		LP.solid_box(root, Vector3(LIMIT_WALL_THICKNESS, 16.0, lim.size.y), Vector3(lc.x + lim.size.x * 0.5 * s, 8.0, lc.y))
		LP.solid_box(root, Vector3(lim.size.x, 16.0, LIMIT_WALL_THICKNESS), Vector3(lc.x, 8.0, lc.y + lim.size.y * 0.5 * s))


## Rectángulo (x, z) de los muros límite del área jugable (eje de cada muro).
static func play_limit_rect(bounds: Dictionary) -> Rect2:
	var wx := float(bounds.get("west_x", -440.0))
	var ex := float(bounds.get("east_x", 480.0))
	var nz := float(bounds.get("north_z", -490.0))
	var sz := float(bounds.get("south_z", 425.0))
	var hw := (ex - wx) * 0.5 + LIMIT_MARGIN_X
	var hd := (sz - nz) * 0.5 + LIMIT_MARGIN_Z
	return Rect2((wx + ex) * 0.5 - hw, (nz + sz) * 0.5 + LIMIT_OFFSET_Z - hd, hw * 2.0, hd * 2.0)


## Remate visible de los muros límite: barrera baja de hormigón por módulos en
## todo el perímetro, con su cara interior en la cara de la colisión, y cierre
## de obra (tablones a franjas sobre postes) donde una calzada llega al borde.
func _build_boundary_barrier(root: Node3D, bounds: Dictionary, road_system: RefCounted) -> void:
	var lim := play_limit_rect(bounds)
	var inner := LIMIT_WALL_THICKNESS * 0.5
	# Lados: origen, dirección de avance, normal hacia adentro y largo.
	var sides: Array = [
		[Vector2(lim.position.x, lim.position.y), Vector2(0, 1), Vector2(1, 0), lim.size.y],
		[Vector2(lim.end.x, lim.position.y), Vector2(0, 1), Vector2(-1, 0), lim.size.y],
		[Vector2(lim.position.x, lim.position.y), Vector2(1, 0), Vector2(0, 1), lim.size.x],
		[Vector2(lim.position.x, lim.end.y), Vector2(1, 0), Vector2(0, -1), lim.size.x],
	]
	var st_body := _new_st()
	var st_light := _new_st()
	var st_dark := _new_st()
	for side in sides:
		var o: Vector2 = side[0]
		var t: Vector2 = side[1]
		var n: Vector2 = side[2]
		var length: float = side[3]
		# Módulos de hormigón (perfil trapecial), con una junta entre cada uno.
		var count := int(ceil(length / BARRIER_MODULE))
		var step := length / float(count)
		for k in count:
			_barrier_prism(st_body, o + t * (float(k) * step + BARRIER_JOINT * 0.5), t, n, step - BARRIER_JOINT,
					inner, inner - BARRIER_BASE, 0.0, BARRIER_HEIGHT, BARRIER_BASE * 0.28)
		# Cierres de obra donde llega una calzada.
		for span in _road_spans_on_side(road_system, o, t, length):
			var s0: float = clampf(float(span[0]) - 1.2, 0.5, length - 0.5)
			var s1: float = clampf(float(span[1]) + 1.2, 0.5, length - 0.5)
			if s1 - s0 < 2.0:
				continue
			var mid_off := inner - BARRIER_BASE * 0.5
			var posts := maxi(2, int(ceil((s1 - s0) / 3.0)) + 1)
			for pi in posts:
				var ps := s0 + (s1 - s0) * float(pi) / float(posts - 1)
				_barrier_prism(st_dark, o + t * (ps - 0.06), t, n, 0.12, mid_off + 0.06, mid_off - 0.06, BARRIER_HEIGHT, 1.75, 0.0)
			for board_y: float in [1.05, 1.45]:
				var stripes := int(ceil((s1 - s0) / 0.6))
				var sl := (s1 - s0) / float(stripes)
				for si in stripes:
					_barrier_prism(st_light if si % 2 == 0 else st_dark, o + t * (s0 + float(si) * sl), t, n, sl,
							mid_off + 0.1, mid_off + 0.06, board_y, board_y + 0.26, 0.0)
	_commit_mesh(root, "LimitBarrier", st_body, LP.mat(COL_BARRIER, 0.05, 1.4))
	_commit_mesh(root, "LimitBarrierStripes", st_light, LP.mat(COL_CURB_YELLOW, 0.04, 0.85))
	_commit_mesh(root, "LimitBarrierPosts", st_dark, LP.mat(COL_ASPHALT, 0.04, 0.94))


## Tramos [desde, hasta] (m a lo largo del lado) donde una calzada cruza ese lado
## del límite, ya unidos si quedan a menos de 4 m.
func _road_spans_on_side(road_system: RefCounted, o: Vector2, t: Vector2, length: float) -> Array:
	var raw: Array = []
	var e := o + t * length
	for seg in road_system.driveable_segments:
		var pts: PackedVector2Array = seg.points
		var half := float(seg.width) * 0.5
		for i in pts.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(pts[i], pts[i + 1], o, e)
			if hit != null:
				var s := ((hit as Vector2) - o).dot(t)
				# Una calle que cruza en diagonal ocupa más ancho sobre el borde.
				var across := absf((pts[i + 1] - pts[i]).normalized().dot(t))
				var reach := half / maxf(sqrt(maxf(1.0 - across * across, 0.0)), 0.35)
				raw.append([s - reach, s + reach])
	raw.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array = []
	for r in raw:
		if not out.is_empty() and float(r[0]) - float(out[-1][1]) < 4.0:
			out[-1][1] = maxf(float(out[-1][1]), float(r[1]))
		else:
			out.append(r)
	return out


## Prisma recto a lo largo de `t` desde `start`, de largo `length`, entre las
## distancias `d_in` y `d_out` hacia adentro del muro y las alturas y0..y1.
## `taper` angosta la cara superior por ambos lados (perfil trapecial).
func _barrier_prism(st: SurfaceTool, start: Vector2, t: Vector2, n: Vector2, length: float,
		d_in: float, d_out: float, y0: float, y1: float, taper: float) -> void:
	var a := start
	var b := start + t * length
	var p := func(base: Vector2, d: float, y: float) -> Vector3:
		var q := base + n * d
		return Vector3(q.x, y, q.y)
	var n3 := Vector3(n.x, 0.0, n.y)
	var t3 := Vector3(t.x, 0.0, t.y)
	# Cara interior, exterior, superior y dos testeros.
	_quad_facing(st, p.call(a, d_in, y0), p.call(b, d_in, y0), p.call(b, d_in - taper, y1), p.call(a, d_in - taper, y1), n3)
	_quad_facing(st, p.call(a, d_out, y0), p.call(b, d_out, y0), p.call(b, d_out + taper, y1), p.call(a, d_out + taper, y1), -n3)
	_quad_facing(st, p.call(a, d_in - taper, y1), p.call(b, d_in - taper, y1), p.call(b, d_out + taper, y1), p.call(a, d_out + taper, y1), Vector3.UP)
	_quad_facing(st, p.call(a, d_in, y0), p.call(a, d_out, y0), p.call(a, d_out + taper, y1), p.call(a, d_in - taper, y1), -t3)
	_quad_facing(st, p.call(b, d_in, y0), p.call(b, d_out, y0), p.call(b, d_out + taper, y1), p.call(b, d_in - taper, y1), t3)
	# Sin cara inferior: no se ve y quedaría coplanar con el tope del módulo.


## Cuadrilátero visible desde el lado hacia donde apunta `facing`.
static func _quad_facing(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, facing: Vector3) -> void:
	# La cara visible mira hacia −(v1−v0)×(v2−v0).
	var flip := (v1 - v0).cross(v2 - v0).dot(facing) > 0.0
	var nrm := facing.normalized()
	st.set_normal(nrm)
	st.add_vertex(v0)
	st.add_vertex(v2 if flip else v1)
	st.add_vertex(v1 if flip else v2)
	st.set_normal(nrm)
	st.add_vertex(v0)
	st.add_vertex(v3 if flip else v2)
	st.add_vertex(v2 if flip else v3)


# --- Respaldo: cintas por tramo, solo si el JSON no trae `surfaces` -------------

func _build_legacy(root: Node3D, road_system: RefCounted, importer: RefCounted) -> void:
	var st_asphalt := _new_st()
	var st_white := _new_st()
	var st_yellow := _new_st()
	for seg in road_system.segments:
		if seg.is_driveable:
			_add_ribbon(st_asphalt, seg.points, seg.width, Y_ASPHALT)
			_add_road_markings(st_white, st_yellow, seg)
	_add_crosswalks(st_white, importer.crossings, road_system)
	_commit_mesh(root, "AsphaltRoads", st_asphalt, LP.mat(COL_ASPHALT, 0.04, 0.94))
	_commit_mesh(root, "MarkingsWhite", st_white, LP.mat(COL_MARKING_WHITE, 0.04, 0.85))
	_commit_mesh(root, "MarkingsYellow", st_yellow, LP.mat(COL_MARKING_YELLOW, 0.04, 0.85))


func _add_ribbon(st: SurfaceTool, pts: PackedVector2Array, width: float, y: float) -> void:
	var half := width * 0.5
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := b - a
		if seg.length_squared() < 0.01:
			continue
		var n := Vector2(-seg.y, seg.x).normalized() * half
		_add_quad_up(
			st,
			Vector3(a.x - n.x, y, a.y - n.y),
			Vector3(a.x + n.x, y, a.y + n.y),
			Vector3(b.x + n.x, y, b.y + n.y),
			Vector3(b.x - n.x, y, b.y - n.y)
		)


func _add_road_markings(st_white: SurfaceTool, st_yellow: SurfaceTool, seg: Dictionary) -> void:
	var pts: PackedVector2Array = seg.points
	var width: float = seg.width
	var lanes: int = seg.lanes
	var oneway: int = seg.oneway
	var is_primary: bool = str(seg.highway).begins_with("primary") or bool(seg.bus_only)

	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := b - a
		var length := d.length()
		if length < 5.0:
			continue
		var dir := d / length
		var right := Vector2(-dir.y, dir.x)

		# Líneas blancas continuas de borde en avenidas principales y secundarias.
		if width >= 7.0:
			var edge_off := width * 0.46
			_add_strip(st_white, a + right * edge_off, b + right * edge_off, 0.11, Y_MARKING)
			_add_strip(st_white, a - right * edge_off, b - right * edge_off, 0.11, Y_MARKING)

		if oneway == 0:
			# Doble línea amarilla central chilena.
			_add_strip(st_yellow, a + right * 0.14, b + right * 0.14, 0.11, Y_MARKING)
			_add_strip(st_yellow, a - right * 0.14, b - right * 0.14, 0.11, Y_MARKING)
		elif lanes >= 2:
			for l in range(1, lanes):
				var off := (-0.5 + float(l) / float(lanes)) * (width * 0.84)
				# En avenidas primarias (Alameda, San Antonio), la pista derecha lleva línea amarilla SOLO BUS.
				if is_primary and l == lanes - 1:
					_add_strip(st_yellow, a + right * off, b + right * off, 0.16, Y_MARKING)
				else:
					_add_dashed_line(st_white, a + right * off, b + right * off, 0.12, 2.8, 3.6, Y_MARKING)

		# Achurado diagonal blanco en bordes de avenidas anchas (>= 10 m, típico de Santiago/Alameda).
		if is_primary and width >= 10.0 and length > 22.0:
			var hatch_off := width * 0.37
			var t := 6.0
			while t < length - 6.0:
				var p_in := a + dir * t + right * (hatch_off - 0.6)
				var p_out := a + dir * (t + 1.4) + right * (hatch_off + 0.6)
				_add_strip(st_white, p_in, p_out, 0.16, Y_MARKING)
				t += 3.2

		# Línea de detención y flecha direccional en el sentido real del tránsito.
		if oneway != 0 and length > 11.0:
			var fwd := dir * float(oneway)
			var stop_pt := (b - fwd * 3.0) if oneway > 0 else (a - fwd * 3.0)
			var r_vec := Vector2(-fwd.y, fwd.x)
			_add_strip(st_white, stop_pt - r_vec * (width * 0.4), stop_pt + r_vec * (width * 0.4), 0.42, Y_MARKING)
			_add_arrow(st_white, (a + b) * 0.5, fwd, 2.6, Y_MARKING)


func _add_crosswalks(st_white: SurfaceTool, osm_crossings: Array, road_system: RefCounted) -> void:
	for cr in osm_crossings:
		var pos := Vector3(float(cr.get("x", 0.0)), 0.0, float(cr.get("z", 0.0)))
		var seg: Dictionary = road_system.nearest_driveable(pos, 12.0)
		if seg.is_empty():
			continue
		var p2 := Vector2(pos.x, pos.z)
		var pts: PackedVector2Array = seg.points
		var best_dir := seg.dir_2d as Vector2
		var best_cp := p2
		var best_d := 999.0
		for i in pts.size() - 1:
			var cp := Geometry2D.get_closest_point_to_segment(p2, pts[i], pts[i + 1])
			var d := p2.distance_to(cp)
			if d < best_d:
				best_d = d
				best_cp = cp
				best_dir = (pts[i + 1] - pts[i]).normalized()

		var right := Vector2(-best_dir.y, best_dir.x)
		var w: float = minf(seg.width * 0.86, 10.5)
		var stripes := int(clampf(w / 1.05, 4.0, 9.0))
		for s in stripes:
			var t := -0.5 + (float(s) + 0.5) / float(stripes)
			var center := best_cp + right * (t * w)
			_add_strip(st_white, center - best_dir * 1.25, center + best_dir * 1.25, 0.48, Y_MARKING)


func _add_dashed_line(st: SurfaceTool, a: Vector2, b: Vector2, thickness: float, dash: float, gap: float, y: float) -> void:
	var d := b - a
	var total := d.length()
	if total < 0.5:
		return
	var dir := d / total
	var t := 0.0
	while t < total:
		var end_t := minf(t + dash, total)
		_add_strip(st, a + dir * t, a + dir * end_t, thickness, y)
		t += dash + gap


func _add_strip(st: SurfaceTool, a: Vector2, b: Vector2, thickness: float, y: float) -> void:
	var d := b - a
	if d.length_squared() < 0.001:
		return
	var n := Vector2(-d.y, d.x).normalized() * (thickness * 0.5)
	_add_quad_up(
		st,
		Vector3(a.x - n.x, y, a.y - n.y),
		Vector3(a.x + n.x, y, a.y + n.y),
		Vector3(b.x + n.x, y, b.y + n.y),
		Vector3(b.x - n.x, y, b.y - n.y)
	)


func _add_arrow(st: SurfaceTool, center: Vector2, fwd: Vector2, length: float, y: float) -> void:
	var right := Vector2(-fwd.y, fwd.x)
	var tail := center - fwd * (length * 0.42)
	var neck := center + fwd * (length * 0.14)
	var tip := center + fwd * (length * 0.58)
	_add_strip(st, tail, neck, 0.30, y)
	var p1 := Vector3((neck - right * 0.7).x, y, (neck - right * 0.7).y)
	var p2 := Vector3((neck + right * 0.7).x, y, (neck + right * 0.7).y)
	var p3 := Vector3(tip.x, y, tip.y)
	st.set_normal(Vector3.UP)
	st.add_vertex(p1)
	st.add_vertex(p3)
	st.add_vertex(p2)


func _add_quad_up(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	tri_up(st, v0, v1, v2)
	tri_up(st, v0, v2, v3)


func _commit_mesh(parent: Node3D, node_name: String, st: SurfaceTool, mat: Material) -> void:
	var arr_mesh := st.commit()
	if arr_mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = arr_mesh
	mi.material_override = mat
	parent.add_child(mi)
