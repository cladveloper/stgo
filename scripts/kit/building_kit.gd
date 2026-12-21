extends RefCounted
## Kit de edificios: geometría arquitectónica low poly construida como UNA malla
## por material (SurfaceTool), sin un nodo por pieza. Lo usan los generadores de
## asset-library/buildings/* y los constructores del mundo (scripts/world/*).
##
## - `Mesher`: cajas orientadas, quads, prismas, cilindros, cúpulas, tapas de
##   polígono y muros extruidos. Cada caja queda registrada en la meta
##   "bk_boxes" de la malla para la auditoría de z-fighting
##   (tools/godot/validate_world_precision.gd).
## - `civic_facade_building()`: edificio de huella real (polígono OSM) con el
##   lenguaje del Barrio Cívico de Santiago: zócalo de piedra y pilares en el
##   piso 1, imposta, grilla de pilastras y antepechos con ventanas individuales
##   remetidas, banda de ático, cornisa y techo plano técnico. Admite terrazas
##   escalonadas, pórtico de pilastras de doble altura, torreón esquinero con
##   cúpula y marquesina.
##
## Convenciones: metros, Y arriba; polígonos en el plano XZ como
## PackedVector2Array (x, z), antihorarios con área positiva (x0*z1 - x1*z0).

const LP := preload("res://scripts/lowpoly.gd")


## Acumula geometría por material. `xf` transforma todo lo que se agrega.
class Mesher extends RefCounted:
	var xf := Transform3D.IDENTITY
	var boxes: Array = []
	var _tools := {}
	var _order: Array = []

	func _st(mat: Material) -> SurfaceTool:
		if not _tools.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(mat)
			_tools[mat] = st
			_order.append(mat)
		return _tools[mat]

	## Triángulo con normal plana; se reordena para que mire hacia `n`.
	func tri(mat: Material, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
		var wa := xf * a
		var wb := xf * b
		var wc := xf * c
		var wn := (xf.basis * n).normalized()
		var fn := (wb - wa).cross(wc - wa)
		if fn.length_squared() < 1e-12:
			return
		if fn.dot(wn) < 0.0:
			var t := wb
			wb = wc
			wc = t
		var st := _st(mat)
		# Godot: caras frontales en sentido horario vistas desde fuera.
		for v in [wa, wc, wb]:
			st.set_normal(wn)
			st.add_vertex(v)

	func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		tri(mat, a, b, c, n)
		tri(mat, a, c, d, n)

	## Caja orientada: centro, ejes locales (u, v, w unitarios) y medidas.
	## `skip_bottom` omite la cara inferior (apoyada en el suelo o en otra pieza);
	## `skip_back` omite la cara −w (pegada a un muro, nunca visible).
	func obox(mat: Material, center: Vector3, u: Vector3, v: Vector3, w: Vector3, size: Vector3, skip_bottom := true, skip_back := false) -> void:
		var hu := u * size.x * 0.5
		var hv := v * size.y * 0.5
		var hw := w * size.z * 0.5
		var faces := [
			[w, hu, hv, hw],
			[u, hw, hv, hu], [-u, hw, hv, -hu],
			[v, hu, hw, hv],
		]
		if not skip_back:
			faces.append([-w, hu, hv, -hw])
		if not skip_bottom:
			faces.append([-v, hu, hw, -hv])
		for f in faces:
			var n: Vector3 = f[0]
			var a: Vector3 = f[1]
			var b: Vector3 = f[2]
			var o: Vector3 = center + (f[3] as Vector3)
			quad(mat, o - a - b, o + a - b, o + a + b, o - a + b, n)
		boxes.append([Transform3D(Basis(u, v, w), center), size, skip_bottom, skip_back])

	## Caja alineada al eje Y con rotación de guiñada (grados).
	func box(mat: Material, center: Vector3, size: Vector3, rot_y_deg := 0.0, skip_bottom := true) -> void:
		var b := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
		obox(mat, center, b.x, b.y, b.z, size, skip_bottom)

	## Caja apoyada en un tramo de fachada: `a`→`b` en XZ, `out` normal exterior.
	## t0..t1 a lo largo del tramo (m), y0..y1 en altura, d0..d1 hacia afuera.
	## Sin cara trasera salvo `back` = true (piezas que se ven por detrás).
	func facade_box(mat: Material, a: Vector2, dir: Vector2, out: Vector2, t0: float, t1: float, y0: float, y1: float, d0: float, d1: float, back := false) -> void:
		var tm := (t0 + t1) * 0.5
		var dm := (d0 + d1) * 0.5
		var c2 := a + dir * tm + out * dm
		var u := Vector3(dir.x, 0, dir.y)
		var w := Vector3(out.x, 0, out.y)
		obox(mat, Vector3(c2.x, (y0 + y1) * 0.5, c2.y), u, Vector3.UP, w, Vector3(t1 - t0, y1 - y0, d1 - d0), true, not back)

	## Quad vertical sobre un tramo de fachada a distancia `d` hacia afuera.
	func facade_quad(mat: Material, a: Vector2, dir: Vector2, out: Vector2, t0: float, t1: float, y0: float, y1: float, d: float) -> void:
		var p0 := a + dir * t0 + out * d
		var p1 := a + dir * t1 + out * d
		var n := Vector3(out.x, 0, out.y)
		quad(mat, Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y), Vector3(p1.x, y1, p1.y), Vector3(p0.x, y1, p0.y), n)

	## Prisma triangular (frontón): base `size.x`, alto `size.y`, fondo `size.z`.
	func gable(mat: Material, base_center: Vector3, size: Vector3, rot_y_deg := 0.0) -> void:
		var bs := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
		var hx := bs.x * size.x * 0.5
		var hz := bs.z * size.z * 0.5
		var top := Vector3.UP * size.y
		var c := base_center
		for s in [1.0, -1.0]:
			tri(mat, c - hx + hz * s, c + hx + hz * s, c + top + hz * s, bs.z * s)
		var sl := (top - hx).normalized()
		var nl := bs.z.cross(sl).normalized()
		quad(mat, c - hx - hz, c - hx + hz, c + top + hz, c + top - hz, -bs.x + Vector3.UP)
		quad(mat, c + hx - hz, c + hx + hz, c + top + hz, c + top - hz, bs.x + Vector3.UP)
		boxes.append([Transform3D(bs, c + Vector3.UP * size.y * 0.5), size, true, false])

	## Cilindro vertical (sin tapa inferior). r0 abajo, r1 arriba.
	func cylinder(mat: Material, base: Vector3, r0: float, r1: float, h: float, seg: int, cap_top := true) -> void:
		for i in seg:
			var a0 := TAU * float(i) / float(seg)
			var a1 := TAU * float(i + 1) / float(seg)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n := (d0 + d1).normalized()
			quad(mat, base + d0 * r0, base + d1 * r0, base + d1 * r1 + Vector3.UP * h, base + d0 * r1 + Vector3.UP * h, n)
			if cap_top and r1 > 0.001:
				tri(mat, base + Vector3.UP * h, base + d0 * r1 + Vector3.UP * h, base + d1 * r1 + Vector3.UP * h, Vector3.UP)

	## Anillo horizontal (borde de pileta) entre r_out y r_in a la altura de `center`.
	func ring(mat: Material, center: Vector3, r_out: float, r_in: float, seg: int) -> void:
		for i in seg:
			var a0 := TAU * float(i) / float(seg)
			var a1 := TAU * float(i + 1) / float(seg)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			quad(mat, center + d0 * r_in, center + d1 * r_in, center + d1 * r_out, center + d0 * r_out, Vector3.UP)

	## Media esfera (cúpula) apoyada en `base`.
	func dome(mat: Material, base: Vector3, r: float, seg: int, rings: int, height_scale := 1.0) -> void:
		for j in rings:
			var b0 := PI * 0.5 * float(j) / float(rings)
			var b1 := PI * 0.5 * float(j + 1) / float(rings)
			for i in seg:
				var a0 := TAU * float(i) / float(seg)
				var a1 := TAU * float(i + 1) / float(seg)
				var p00 := base + Vector3(cos(a0) * cos(b0) * r, sin(b0) * r * height_scale, sin(a0) * cos(b0) * r)
				var p10 := base + Vector3(cos(a1) * cos(b0) * r, sin(b0) * r * height_scale, sin(a1) * cos(b0) * r)
				var p01 := base + Vector3(cos(a0) * cos(b1) * r, sin(b1) * r * height_scale, sin(a0) * cos(b1) * r)
				var p11 := base + Vector3(cos(a1) * cos(b1) * r, sin(b1) * r * height_scale, sin(a1) * cos(b1) * r)
				var n := ((p00 + p11) * 0.5 - base).normalized()
				if j == rings - 1:
					tri(mat, p00, p10, p01, n)
				else:
					quad(mat, p00, p10, p11, p01, n)

	## Tapa horizontal de un polígono (mirando arriba o abajo).
	func cap(mat: Material, poly: PackedVector2Array, y: float, up := true) -> void:
		var idx := Geometry2D.triangulate_polygon(poly)
		var n := Vector3.UP if up else Vector3.DOWN
		var i := 0
		while i + 2 < idx.size():
			var a := poly[idx[i]]
			var b := poly[idx[i + 1]]
			var c := poly[idx[i + 2]]
			tri(mat, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), n)
			i += 3

	## Muros de un polígono entre y0 e y1 con normales hacia afuera
	## (`inward` = true para muros de patio vistos desde dentro del hueco).
	func walls(mat: Material, poly: PackedVector2Array, y0: float, y1: float, inward := false) -> void:
		var n := poly.size()
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			var e := b - a
			if e.length() < 0.001:
				continue
			var en := e.normalized()
			var o := Vector2(en.y, -en.x)
			if inward:
				o = -o
			quad(mat, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), Vector3(o.x, 0, o.y))

	## Losa de polígono con cantos (tapa superior + muros perimetrales).
	func slab(top_mat: Material, side_mat: Material, poly: PackedVector2Array, y0: float, y1: float) -> void:
		cap(top_mat, poly, y1, true)
		walls(side_mat, poly, y0, y1)

	func is_empty() -> bool:
		return _order.is_empty()

	## Crea la MeshInstance3D con una superficie por material.
	func commit(parent: Node3D, node_name: String, shadows := true) -> MeshInstance3D:
		if _order.is_empty():
			return null
		var mesh := ArrayMesh.new()
		for mat in _order:
			(_tools[mat] as SurfaceTool).commit(mesh)
		var mi := MeshInstance3D.new()
		mi.name = node_name
		mi.mesh = mesh
		mi.set_meta("bk_boxes", boxes)
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		return mi


# --- Geometría 2D ---------------------------------------------------------------

static func signed_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	var n := poly.size()
	for i in n:
		a += poly[i].x * poly[(i + 1) % n].y - poly[(i + 1) % n].x * poly[i].y
	return a * 0.5


## Normal exterior de la arista a→b de un polígono con área positiva.
static func edge_out(a: Vector2, b: Vector2) -> Vector2:
	var e := (b - a).normalized()
	return Vector2(e.y, -e.x)


static func to_poly(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		if p is Vector2:
			out.append(p)
		else:
			out.append(Vector2(float(p[0]), float(p[1])))
	if signed_area(out) < 0.0:
		out.reverse()
	return out


## Quita vértices casi colineales (< `min_deg`) y aristas cortas (< `min_len`),
## para que dos fachadas contiguas nunca queden casi coplanares.
static func simplify(poly: PackedVector2Array, min_len := 0.8, min_deg := 9.0) -> PackedVector2Array:
	var pts := poly.duplicate()
	var changed := true
	while changed and pts.size() > 3:
		changed = false
		var n := pts.size()
		for i in n:
			var p0 := pts[(i - 1 + n) % n]
			var p1 := pts[i]
			var p2 := pts[(i + 1) % n]
			var d0 := p1 - p0
			var d1 := p2 - p1
			if d1.length() < min_len or d0.length() < 0.001:
				pts.remove_at(i)
				changed = true
				break
			var ang := absf(rad_to_deg(d0.angle_to(d1)))
			if ang < min_deg:
				pts.remove_at(i)
				changed = true
				break
	return pts


## Desplaza un polígono hacia afuera (d > 0) o adentro (d < 0) con inglete,
## conservando la cantidad de vértices (anillos de soleras, bordes de agua).
static func offset_miter(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var p0 := poly[(i - 1 + n) % n]
		var p1 := poly[i]
		var p2 := poly[(i + 1) % n]
		var n0 := edge_out(p0, p1)
		var n1 := edge_out(p1, p2)
		var bis := (n0 + n1)
		if bis.length() < 0.01:
			bis = n0
		bis = bis.normalized()
		var cosh := maxf(bis.dot(n0), 0.35)
		out.append(p1 + bis * (d / cosh))
	return out


## Máximo que sobresale una fachada del kit fuera de su huella (cornisas,
## balcones, imposta); los pórticos colosales llegan a 0,9 m.
const FACADE_PROTRUSION := 0.65


## Envolvente real de un edificio del kit: cada arista desplazada hacia afuera
## lo que sobresale su fachada (0 en medianeras). Sirve para auditar que ningún
## voladizo entre en otro edificio ni sobre la calzada.
static func envelope(poly: PackedVector2Array, party_edges: Array, d := FACADE_PROTRUSION) -> PackedVector2Array:
	var n := poly.size()
	var lines := []
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var off := edge_out(a, b) * (0.0 if party_edges.has(i) else d)
		lines.append([a + off, b + off])
	var out := PackedVector2Array()
	for i in n:
		var l0: Array = lines[(i - 1 + n) % n]
		var l1: Array = lines[i]
		var x: Variant = Geometry2D.line_intersects_line(l0[0], (l0[1] as Vector2) - (l0[0] as Vector2), l1[0], (l1[1] as Vector2) - (l1[0] as Vector2))
		if x == null or (x as Vector2).distance_to(poly[i]) > d * 4.0 + 0.01:
			out.append(l1[0])
		else:
			out.append(x)
	return out


## Mayor polígono resultante de Geometry2D.offset_polygon (para terrazas).
static func offset_largest(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var res := Geometry2D.offset_polygon(poly, d, Geometry2D.JOIN_MITER)
	var best := PackedVector2Array()
	var best_a := 0.0
	for r in res:
		var a := absf(signed_area(r))
		if a > best_a and not Geometry2D.is_polygon_clockwise(r) == (signed_area(r) < 0.0) or a > best_a:
			best_a = a
			best = r
	if signed_area(best) < 0.0:
		best.reverse()
	return best


static func centroid(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in poly:
		c += p
	return c / maxf(1.0, float(poly.size()))


## Colisión: descomposición convexa del polígono extruida entre y0 e y1.
static func solid_polygon(parent: Node3D, poly: PackedVector2Array, y0: float, y1: float, body_name := "Colision") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	parent.add_child(body)
	for part in Geometry2D.decompose_polygon_in_convex(poly):
		var pts := PackedVector3Array()
		for p in part:
			pts.append(Vector3(p.x, y0, p.y))
			pts.append(Vector3(p.x, y1, p.y))
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	return body


# --- Materiales -----------------------------------------------------------------

## Vidrio sobrio del Barrio Cívico (gris azulado, nunca azul saturado).
static func glass_material(color := Color("2b3b49"), metallic := 0.45, roughness := 0.22) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	m.vertex_color_is_srgb = true
	return m


## Juego de materiales de un edificio cívico a partir de colores de la ficha.
static func civic_materials(p: Dictionary) -> Dictionary:
	return {
		"wall": LP.mat(LP.col(p.get("wall_color", "#d6d0c4")), 0.05, 1.8),
		"trim": LP.mat(LP.col(p.get("trim_color", "#ddd7cb")), 0.04, 1.8),
		"stone": LP.mat(LP.col(p.get("stone_color", "#ccc5b8")), 0.05, 1.4),
		"plinth": LP.mat(LP.col(p.get("plinth_color", "#8f8a82")), 0.05, 1.2),
		"roof": LP.mat(LP.col(p.get("roof_color", "#79726a")), 0.05, 2.4),
		"glass": glass_material(LP.col(p.get("glass_color", "#2b3b49"))),
	}


# --- Edificio cívico de huella real ---------------------------------------------

## Las bandas horizontales terminan 1 cm antes que los pilares de esquina para
## que sus testeros no queden coplanares (z-fighting).
const BAND_EPS := 0.01

const CIVIC_DEFAULTS := {
	"levels": 8,
	"floor_h": 3.5,
	"base_h": 4.8,        # piso 1 (zócalo + pilares de piedra)
	"bay": 3.6,           # ancho de vano
	"party_edges": [],    # índices de aristas medianeras (sin fachada)
	"tiers": [],          # [[retranqueo_m, pisos_extra], …] terrazas escalonadas
	# Rasgos singulares. La arista se elige por `normal` (normal exterior
	# aproximada) y `near` (punto local cercano); `half` = semiancho en metros.
	"portico": {},        # {"normal": [x, z], "near": [x, z], "half": m, "levels": 2, "pilasters": n}
	"corner_tower": {},   # {"center": [x, z], "radius": m, "extra": m}
	"marquee": {},        # {"normal": [x, z], "near": [x, z], "width": m, "text": "…"}
	"roof_boxes": true,
	"door_edges": [],     # aristas con acceso central (sin zócalo en el vano central)
}


## Construye un edificio cívico en `m` (coordenadas de `m.xf`). `poly` en XZ.
## Devuelve la altura total de la cornisa más alta.
static func civic_facade_building(m: Mesher, mats: Dictionary, poly_in: PackedVector2Array, params := {}) -> float:
	var p := CIVIC_DEFAULTS.merged(params, true)
	var poly := simplify(poly_in) if bool(p.get("simplify", true)) else poly_in
	if poly.size() < 3:
		return 0.0
	var levels: int = maxi(1, int(p.levels))
	var top: float = float(p.base_h) + 0.4 + float(levels - 1) * float(p.floor_h) + 0.9
	if levels == 1:
		top = float(p.base_h) + 0.4
	_resolve_features(poly, p)
	civic_volume(m, mats, poly, 0.0, top, p, true)
	var cur := poly
	var y := top
	var t_idx := 0
	for t in p.tiers:
		var inset := float(t[0])
		var extra := int(t[1])
		var sub := offset_largest(cur, -inset)
		if sub.size() < 3 or absf(signed_area(sub)) < 40.0:
			break
		sub = simplify(sub)
		var h := float(extra) * float(p.floor_h) + 0.9
		var tp := p.duplicate()
		tp["party_edges"] = []
		tp["portico"] = {}
		tp["marquee"] = {}
		tp["corner_tower"] = {}
		tp["door_edges"] = []
		civic_volume(m, mats, sub, y + 0.5, y + 0.5 + h, tp, false)
		cur = sub
		y = y + 0.5 + h
		t_idx += 1
	if bool(p.roof_boxes):
		_roof_machinery(m, mats, cur, y + 0.5)
	if not (p.corner_tower as Dictionary).is_empty():
		corner_tower(m, mats, poly, top, p.corner_tower)
	if not (p.portico as Dictionary).is_empty():
		_portico(m, mats, poly, p)
	return y + 0.5


## Un volumen: núcleo de vidrio, fachadas por arista, cornisa y techo.
## `with_base` = true agrega el piso 1 de piedra (zócalo + pilares + imposta).
static func civic_volume(m: Mesher, mats: Dictionary, poly: PackedVector2Array, y0: float, top: float, p: Dictionary, with_base: bool) -> void:
	var n := poly.size()
	var party: Array = p.party_edges
	var base_h: float = float(p.base_h) if with_base else 0.0
	var floor_h: float = p.floor_h
	var bay: float = p.bay
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var L := a.distance_to(b)
		var dir := (b - a) / L
		var out := edge_out(a, b)
		var is_party := party.has(i)
		# Núcleo: vidrio en fachadas, muro liso en medianeras.
		var core_mat: Material = mats.wall if (is_party or L < 2.6) else mats.glass
		m.quad(core_mat, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y), Vector3(out.x, 0, out.y))
		if is_party:
			continue
		if L < 2.6:
			m.facade_box(mats.wall, a, dir, out, BAND_EPS, L - BAND_EPS, y0, top - 0.9, 0.0, 0.3)
			m.facade_box(mats.trim, a, dir, out, BAND_EPS, L - BAND_EPS, top - 0.9, top, 0.0, 0.24)
			m.facade_box(mats.trim, a, dir, out, BAND_EPS, L - BAND_EPS, top, top + 0.5, -0.3, 0.6)
			continue
		var nb := maxi(1, int(round(L / bay)))
		var bw := L / float(nb)
		var ys := y0 + base_h
		if with_base:
			var door := (p.door_edges as Array).has(i)
			# Zócalo de piedra oscura (con vano de acceso en el centro si corresponde).
			if door and nb >= 3:
				var mid := nb / 2
				m.facade_box(mats.plinth, a, dir, out, BAND_EPS, float(mid) * bw, y0, y0 + 0.7, 0.0, 0.4)
				m.facade_box(mats.plinth, a, dir, out, float(mid + 1) * bw, L - BAND_EPS, y0, y0 + 0.7, 0.0, 0.4)
			else:
				m.facade_box(mats.plinth, a, dir, out, BAND_EPS, L - BAND_EPS, y0, y0 + 0.7, 0.0, 0.4)
			# Pilares de piedra del piso 1.
			for k in nb + 1:
				var pw := 1.3 if (k == 0 or k == nb) else 1.1
				var t0 := clampf(float(k) * bw - pw * 0.5, 0.0, L - pw)
				m.facade_box(mats.stone, a, dir, out, t0, t0 + pw, y0, ys - 0.8, 0.0, 0.46)
			# Dintel y cornisa de imposta.
			m.facade_box(mats.stone, a, dir, out, BAND_EPS, L - BAND_EPS, ys - 0.8, ys, 0.0, 0.4)
			m.facade_box(mats.trim, a, dir, out, BAND_EPS, L - BAND_EPS, ys, ys + 0.4, 0.0, 0.55)
			ys += 0.4
		# Pisos superiores: pilastras continuas + antepechos por piso.
		for k in nb + 1:
			var pw := 1.0 if (k == 0 or k == nb) else 0.8
			var t0 := clampf(float(k) * bw - pw * 0.5, 0.0, L - pw)
			m.facade_box(mats.wall, a, dir, out, t0, t0 + pw, ys, top - 0.9, 0.0, 0.34)
		var yy := ys
		while yy < top - 0.9 - 0.5:
			m.facade_box(mats.wall, a, dir, out, BAND_EPS, L - BAND_EPS, yy, minf(yy + 1.0, top - 0.9), 0.0, 0.24)
			yy += floor_h
		# Banda de ático y cornisa.
		m.facade_box(mats.trim, a, dir, out, BAND_EPS, L - BAND_EPS, top - 0.9, top, 0.0, 0.24)
		m.facade_box(mats.trim, a, dir, out, BAND_EPS, L - BAND_EPS, top, top + 0.5, -0.3, 0.6)
		var mq: Dictionary = p.marquee
		if not mq.is_empty() and int(mq.get("edge", -1)) == i:
			_marquee(m, mats, a, dir, out, mq)
	m.cap(mats.roof, poly, top + 0.3, true)


## Arista cuya normal exterior se parece más a `normal` y que pasa más cerca de `near`.
static func find_edge(poly: PackedVector2Array, normal: Vector2, near: Vector2) -> int:
	var best := -1
	var best_score := 1e9
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		if a.distance_to(b) < 3.0:
			continue
		var o := edge_out(a, b)
		if o.dot(normal.normalized()) < 0.8:
			continue
		var cp := Geometry2D.get_closest_point_to_segment(near, a, b)
		var score := cp.distance_to(near)
		if score < best_score:
			best_score = score
			best = i
	return best


## Convierte `normal`/`near` de pórtico y marquesina en índice de arista y tramo.
static func _resolve_features(poly: PackedVector2Array, p: Dictionary) -> void:
	for key in ["portico", "marquee"]:
		var f: Dictionary = (p[key] as Dictionary).duplicate()
		if f.is_empty() or not f.has("normal"):
			continue
		var nrm := Vector2(float(f.normal[0]), float(f.normal[1]))
		var near := Vector2(float(f.near[0]), float(f.near[1]))
		var i := find_edge(poly, nrm, near)
		if i < 0:
			p[key] = {}
			continue
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var L := a.distance_to(b)
		var t := clampf((near - a).dot((b - a) / L), 0.0, L)
		f["edge"] = i
		f["t"] = t
		var half := float(f.get("half", 10.0))
		f["t0"] = clampf(t - half, 1.0, L - 1.0)
		f["t1"] = clampf(t + half, 1.0, L - 1.0)
		p[key] = f


static func _roof_machinery(m: Mesher, mats: Dictionary, poly: PackedVector2Array, y: float) -> void:
	var c := centroid(poly)
	if not Geometry2D.is_point_in_polygon(c, poly):
		return
	var e := poly[1] - poly[0]
	var rot := -rad_to_deg(atan2(e.y, e.x))
	var span := sqrt(absf(signed_area(poly))) * 0.28
	if span < 3.0:
		return
	m.box(mats.roof, Vector3(c.x, y + 1.4, c.y), Vector3(span, 2.6, span * 0.7), rot)
	m.box(mats.trim, Vector3(c.x, y + 2.85, c.y), Vector3(span + 0.4, 0.3, span * 0.7 + 0.4), rot)


## Pilastras colosales de doble altura sobre una arista (acceso monumental).
static func _portico(m: Mesher, mats: Dictionary, poly: PackedVector2Array, p: Dictionary) -> void:
	var pc: Dictionary = p.portico
	var i := int(pc.get("edge", -1))
	var n := poly.size()
	if i < 0 or i >= n:
		return
	var a := poly[i]
	var b := poly[(i + 1) % n]
	var L := a.distance_to(b)
	var dir := (b - a) / L
	var out := edge_out(a, b)
	var t0 := clampf(float(pc.get("t0", L * 0.25)), 0.0, L)
	var t1 := clampf(float(pc.get("t1", L * 0.75)), t0 + 2.0, L)
	var h := float(p.base_h) + 0.4 + float(pc.get("levels", 2) - 1) * float(p.floor_h) + 0.6
	var cnt := maxi(2, int(pc.get("pilasters", 6)))
	var step := (t1 - t0) / float(cnt - 1)
	for k in cnt:
		var tc := t0 + float(k) * step
		m.facade_box(mats.stone, a, dir, out, tc - 0.6, tc + 0.6, 0.0, h, 0.0, 0.8)
		m.facade_box(mats.trim, a, dir, out, tc - 0.75, tc + 0.75, h, h + 0.5, 0.0, 0.9)
	m.facade_box(mats.trim, a, dir, out, t0 - 0.9, t1 + 0.9, h + 0.5, h + 1.4, 0.0, 0.7)


## Torreón cilíndrico en una esquina, con cúpula y linterna (p. ej. Intendencia).
static func corner_tower(m: Mesher, mats: Dictionary, poly: PackedVector2Array, top: float, ct: Dictionary) -> void:
	var r := float(ct.get("radius", 4.5))
	var c := Vector2(float(ct.center[0]), float(ct.center[1]))
	var extra := float(ct.get("extra", 4.0))
	var base := Vector3(c.x, 0.0, c.y)
	m.cylinder(mats.stone, base, r, r, 0.8, 12, false)
	m.cylinder(mats.wall, base + Vector3.UP * 0.8, r * 0.96, r * 0.96, top + extra - 0.8, 12, false)
	m.cylinder(mats.trim, base + Vector3.UP * (top + extra), r * 1.08, r * 1.08, 0.5, 12, true)
	m.cylinder(mats.wall, base + Vector3.UP * (top + extra + 0.5), r * 0.8, r * 0.8, 1.6, 12, false)
	m.dome(mats.roof, base + Vector3.UP * (top + extra + 2.1), r * 0.84, 12, 4, 1.15)
	m.cylinder(mats.trim, base + Vector3.UP * (top + extra + 2.1 + r * 0.84 * 1.15 - 0.2), 0.7, 0.6, 1.6, 8, true)
	m.cylinder(mats.roof, base + Vector3.UP * (top + extra + 3.5 + r * 0.84 * 1.15), 0.5, 0.0, 1.4, 8, false)
	# Ventanas del torreón (bandas oscuras entre pilastras).
	for k in 6:
		var ang := TAU * (float(k) + 0.5) / 6.0
		var d := Vector3(cos(ang), 0, sin(ang))
		var yy := 6.0
		while yy < top + extra - 2.0:
			var cpos := base + d * (r * 0.96 + 0.02) + Vector3.UP * (yy + 1.1)
			m.box(mats.glass, cpos, Vector3(1.3, 2.2, 0.08), -rad_to_deg(atan2(d.z, d.x)) + 90.0)
			yy += 3.6


## Marquesina en voladizo sobre un acceso (teatros, accesos ministeriales).
static func _marquee(m: Mesher, mats: Dictionary, a: Vector2, dir: Vector2, out: Vector2, mq: Dictionary) -> void:
	var tc := float(mq.get("t", 10.0))
	var w := float(mq.get("width", 9.0))
	var y := float(mq.get("y", 3.9))
	m.facade_box(mats.plinth, a, dir, out, tc - w * 0.5, tc + w * 0.5, y, y + 0.45, 0.6, 2.8)
	m.facade_box(mats.trim, a, dir, out, tc - w * 0.5 - 0.1, tc + w * 0.5 + 0.1, y + 0.45, y + 1.35, 2.5, 2.9)


## Coloca el Label3D de una marquesina (fuera de la malla horneada).
static func marquee_label(parent: Node3D, poly_in: PackedVector2Array, mq: Dictionary, xf := Transform3D.IDENTITY) -> Label3D:
	var poly := simplify(poly_in)
	var tmp := {"marquee": mq.duplicate(), "portico": {}}
	_resolve_features(poly, tmp)
	mq = tmp.marquee
	var i := int(mq.get("edge", -1))
	if i < 0 or i >= poly.size():
		return null
	var a := poly[i]
	var b := poly[(i + 1) % poly.size()]
	var dir := (b - a).normalized()
	var out := edge_out(a, b)
	var tc := float(mq.get("t", 10.0))
	var y := float(mq.get("y", 3.9))
	var p2 := a + dir * tc + out * 2.92
	var lbl := Label3D.new()
	lbl.name = "Marquesina"
	lbl.text = str(mq.get("text", ""))
	lbl.font_size = 64
	lbl.pixel_size = 0.0075
	lbl.outline_size = 0
	lbl.modulate = Color("f4e6b8")
	lbl.double_sided = false
	var fwd := Vector3(out.x, 0, out.y)
	var bs := Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, fwd)
	lbl.transform = xf * Transform3D(bs, Vector3(p2.x, y + 0.9, p2.y))
	parent.add_child(lbl)
	return lbl


# --- Edificio clásico (neoclásico santiaguino) -----------------------------------

const CLASSIC_DEFAULTS := {
	"levels": 2,
	"floor_h": 5.2,
	"bay": 4.8,
	"party_edges": [],
	"arcade_normals": [],   # normales exteriores [x, z] de las aristas con galería en el piso 1
	"arcade_depth": 4.5,
	"balustrade": true,
	"mansard": 0.0,         # alto de mansarda (0 = techo plano tras balaustrada)
	"balconies": true,
	"pilasters": true,
	"wall_color": "#ddd4c3",
	"trim_color": "#ede7da",
	"plinth_color": "#96928a",
	"roof_color": "#646b66",
	"glass_color": "#2b3640",
	"iron_color": "#1e2126",
}


static func classic_materials(p: Dictionary) -> Dictionary:
	return {
		"wall": LP.mat(LP.col(p.get("wall_color", "#ddd4c3")), 0.04, 1.8),
		"trim": LP.mat(LP.col(p.get("trim_color", "#ede7da")), 0.03, 1.8),
		"plinth": LP.mat(LP.col(p.get("plinth_color", "#96928a")), 0.05, 1.3),
		"roof": LP.mat(LP.col(p.get("roof_color", "#646b66")), 0.04, 2.2),
		"glass": glass_material(LP.col(p.get("glass_color", "#2b3640")), 0.3, 0.3),
		"iron": LP.mat(LP.col(p.get("iron_color", "#1e2126")), 0.03, 0.8),
	}


## Edificio neoclásico sobre una huella: zócalo, imposta por piso, pilastras,
## ventanas con marco y reja (piso 1) o balcón y sombrerete (pisos altos),
## cornisa, balaustrada o mansarda con lucarnas, y galería (portal) en las
## aristas indicadas. Devuelve la altura de la cornisa.
static func classic_building(m: Mesher, mats: Dictionary, poly_in: PackedVector2Array, params := {}) -> float:
	var p := CLASSIC_DEFAULTS.merged(params, true)
	var poly := simplify(poly_in) if bool(p.get("simplify", true)) else poly_in
	if poly.size() < 3:
		return 0.0
	var fh: float = p.floor_h
	var H: float = fh * float(p.levels)
	var n := poly.size()
	var arc_d: float = p.arcade_depth
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var L := a.distance_to(b)
		if L < 0.05:
			continue
		var dir := (b - a) / L
		var out := edge_out(a, b)
		var n3 := Vector3(out.x, 0, out.y)
		var party := (p.party_edges as Array).has(i)
		var arcade := false
		for an in p.arcade_normals:
			if out.dot(Vector2(float(an[0]), float(an[1])).normalized()) > 0.85 and L > 8.0:
				arcade = true
		var y_core0 := fh if arcade else 0.0
		m.quad(mats.wall, Vector3(a.x, y_core0, a.y), Vector3(b.x, y_core0, b.y), Vector3(b.x, H, b.y), Vector3(a.x, H, a.y), n3)
		if party:
			continue
		var e0 := BAND_EPS
		var e1 := L - BAND_EPS
		if arcade:
			classic_arcade(m, mats, a, dir, out, L, fh, arc_d, float(p.bay))
		else:
			m.facade_box(mats.plinth, a, dir, out, e0, e1, 0.0, float(p.get("plinth_h", 0.9)), 0.0, 0.3)
		for f in range(1, int(p.levels)):
			m.facade_box(mats.trim, a, dir, out, e0, e1, fh * float(f) - 0.2, fh * float(f) + 0.2, 0.0, 0.32)
		m.facade_box(mats.trim, a, dir, out, e0, e1, H - 0.9, H - 0.5, 0.0, 0.36)
		m.facade_box(mats.trim, a, dir, out, e0, e1, H - 0.5, H, -0.3, 0.62)
		if L < 3.0:
			continue
		var nb := maxi(1, int(round(L / float(p.bay))))
		var bw := L / float(nb)
		if bool(p.pilasters):
			for k in range(1, nb):
				var tp := float(k) * bw
				m.facade_box(mats.wall, a, dir, out, tp - 0.35, tp + 0.35, fh if arcade else float(p.get("plinth_h", 0.9)), H - 0.9, 0.0, 0.22)
		for j in nb:
			var tc := (float(j) + 0.5) * bw
			for f in int(p.levels):
				if f == 0 and arcade:
					continue
				var y0 := float(f) * fh + (1.3 if f == 0 else 1.0)
				var y1 := float(f + 1) * fh - (1.0 if f < int(p.levels) - 1 else 1.5)
				classic_window(m, mats, a, dir, out, tc, y0, y1, minf(bw * 0.2, 0.95), f > 0 and bool(p.balconies), f == 0)
		if bool(p.balustrade) and float(p.mansard) <= 0.0:
			balustrade(m, mats, a, dir, out, 0.0, L, H, float(p.bay))
	if float(p.mansard) > 0.0:
		mansard(m, mats, poly, H, float(p.mansard), p)
	else:
		m.cap(mats.roof, poly, H - 0.05, true)
	return H


## Galería del piso 1: pilares con arcos (dintel) sobre la línea de fachada,
## fondo de vitrinas retranqueado y cielo de la galería.
static func classic_arcade(m: Mesher, mats: Dictionary, a: Vector2, dir: Vector2, out: Vector2, L: float, fh: float, depth: float, bay: float) -> void:
	var inn := -out
	var b := a + dir * L
	var a_in := a + inn * depth
	var b_in := b + inn * depth
	# Fondo (vitrinas) y cielo.
	m.quad(mats.wall, Vector3(a_in.x, 0, a_in.y), Vector3(b_in.x, 0, b_in.y), Vector3(b_in.x, fh, b_in.y), Vector3(a_in.x, fh, a_in.y), Vector3(out.x, 0, out.y))
	m.quad(mats.wall, Vector3(a.x, fh, a.y), Vector3(b.x, fh, b.y), Vector3(b_in.x, fh, b_in.y), Vector3(a_in.x, fh, a_in.y), Vector3.DOWN)
	var nb := maxi(1, int(round(L / bay)))
	var bw := L / float(nb)
	for j in nb:
		var tc := (float(j) + 0.5) * bw
		m.facade_quad(mats.glass, a_in, dir, out, tc - bw * 0.32, tc + bw * 0.32, 0.4, fh - 1.4, 0.04)
	# Pilares y arcos (enjuta rectangular con clave) sobre la línea de fachada.
	for k in nb + 1:
		var tp := clampf(float(k) * bw, 0.45, L - 0.45)
		m.facade_box(mats.plinth, a, dir, out, tp - 0.45, tp + 0.45, 0.0, 0.6, -0.9, 0.12)
		m.facade_box(mats.trim, a, dir, out, tp - 0.4, tp + 0.4, 0.6, fh - 1.2, -0.8, 0.08)
	m.facade_box(mats.trim, a, dir, out, BAND_EPS, L - BAND_EPS, fh - 1.2, fh - 0.2, -0.8, 0.06)
	for j in nb:
		var tc := (float(j) + 0.5) * bw
		m.facade_box(mats.trim, a, dir, out, tc - 0.25, tc + 0.25, fh - 1.35, fh - 1.1, 0.0, 0.14)


## Ventana clásica con marco, vidrio y reja o balcón con sombrerete.
## Rejas solo en el piso 1 (`grille`); los pisos altos sin balcón llevan marco y vidrio.
static func classic_window(m: Mesher, mats: Dictionary, a: Vector2, dir: Vector2, out: Vector2, tc: float, y0: float, y1: float, hw: float, balcony: bool, grille := true) -> void:
	m.facade_box(mats.trim, a, dir, out, tc - hw - 0.22, tc + hw + 0.22, y0 - 0.18, y1 + 0.18, 0.0, 0.13)
	m.facade_quad(mats.glass, a, dir, out, tc - hw, tc + hw, y0, y1, 0.15)
	if balcony:
		m.facade_box(mats.trim, a, dir, out, tc - hw - 0.4, tc + hw + 0.4, y1 + 0.18, y1 + 0.45, 0.0, 0.32)
		m.facade_quad(mats.trim, a, dir, out, tc - hw - 0.35, tc + hw + 0.35, y0 - 0.38, y0 - 0.18, 0.62)
		m.facade_quad(mats.iron, a, dir, out, tc - hw - 0.3, tc + hw + 0.3, y0 - 0.18, y0 + 0.75, 0.58)
	elif grille:
		for k in 3:
			var tb := tc - hw * 0.5 + float(k) * hw * 0.5
			m.facade_quad(mats.iron, a, dir, out, tb - 0.04, tb + 0.04, y0, y1, 0.22)


## Balaustrada con pedestales y remates sobre una cornisa.
static func balustrade(m: Mesher, mats: Dictionary, a: Vector2, dir: Vector2, out: Vector2, t0: float, t1: float, y: float, bay: float) -> void:
	if t1 - t0 < 1.0:
		return
	m.facade_box(mats.trim, a, dir, out, t0, t1, y, y + 0.25, -0.35, 0.18, true)
	m.facade_box(mats.wall, a, dir, out, t0, t1, y + 0.25, y + 1.0, -0.25, 0.04, true)
	m.facade_box(mats.trim, a, dir, out, t0, t1, y + 1.0, y + 1.22, -0.35, 0.16, true)
	var n := maxi(1, int(round((t1 - t0) / bay)))
	for k in n + 1:
		var tc := clampf(t0 + float(k) * (t1 - t0) / float(n), t0 + 0.33, t1 - 0.33)
		m.facade_box(mats.trim, a, dir, out, tc - 0.3, tc + 0.3, y + 0.25, y + 1.3, -0.3, 0.24, true)
		var c2 := a + dir * tc + out * -0.03
		m.cylinder(mats.trim, Vector3(c2.x, y + 1.3, c2.y), 0.2, 0.0, 0.7, 4, false)


## Mansarda: faldones inclinados desde la cornisa hasta un polígono retranqueado,
## con lucarnas cada dos vanos y tapa superior.
static func mansard(m: Mesher, mats: Dictionary, poly: PackedVector2Array, H: float, mh: float, p: Dictionary) -> void:
	var inner := offset_miter(poly, -mh * 0.55)
	var n := poly.size()
	for i in n:
		var j := (i + 1) % n
		var o := edge_out(poly[i], poly[j])
		var nrm := (Vector3(o.x, 0, o.y) * mh + Vector3.UP * mh * 0.55).normalized()
		m.quad(mats.roof, Vector3(poly[i].x, H, poly[i].y), Vector3(poly[j].x, H, poly[j].y), Vector3(inner[j].x, H + mh, inner[j].y), Vector3(inner[i].x, H + mh, inner[i].y), nrm)
		if (p.party_edges as Array).has(i):
			continue
		var L := poly[i].distance_to(poly[j])
		var dir := (poly[j] - poly[i]) / L
		var nb := int(L / (float(p.bay) * 2.0))
		for k in nb:
			var tc := (float(k) + 0.5) * L / float(nb)
			var base := poly[i] + dir * tc - o * (mh * 0.2)
			var bs := Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(o.x, 0, o.y))
			m.obox(mats.trim, Vector3(base.x, H + mh * 0.45, base.y), bs.x, bs.y, bs.z, Vector3(1.6, mh * 0.7, 1.0))
			m.gable(mats.roof, Vector3(base.x, H + mh * 0.8, base.y), Vector3(1.9, 0.8, 1.2), -rad_to_deg(atan2(o.y, o.x)) + 90.0)
			m.facade_quad(mats.glass, base, dir, o, -0.5, 0.5, H + mh * 0.2, H + mh * 0.65, 0.52)
	m.cap(mats.roof, inner, H + mh, true)


# --- Torre de muro cortina --------------------------------------------------------

## Torre moderna de vidrio gris-petróleo con grilla estructural visible: losas
## por piso, montantes cada `mullion` m, podio comercial de piedra y remate
## escalonado. Devuelve la altura total.
static func curtain_wall_building(m: Mesher, mats: Dictionary, poly_in: PackedVector2Array, params := {}) -> float:
	var p := {"levels": 20, "floor_h": 2.9, "podium_levels": 2, "podium_h": 4.2, "mullion": 1.6, "crown_inset": 3.0, "party_edges": []}.merged(params, true)
	var poly := simplify(poly_in) if bool(p.get("simplify", true)) else poly_in
	var podium := float(p.podium_levels) * float(p.podium_h)
	var H := podium + float(int(p.levels) - int(p.podium_levels)) * float(p.floor_h)
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var L := a.distance_to(b)
		if L < 0.05:
			continue
		var dir := (b - a) / L
		var out := edge_out(a, b)
		var n3 := Vector3(out.x, 0, out.y)
		var party := (p.party_edges as Array).has(i)
		m.quad(mats.glass if not party else mats.wall, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, H, b.y), Vector3(a.x, H, a.y), n3)
		if party:
			continue
		# Podio de piedra con vitrinas.
		var nb := maxi(1, int(round(L / 4.0)))
		var bw := L / float(nb)
		for k in nb + 1:
			var tp := clampf(float(k) * bw, 0.4, L - 0.4)
			m.facade_box(mats.stone, a, dir, out, tp - 0.4, tp + 0.4, 0.0, podium - 0.9, 0.0, 0.42)
		m.facade_box(mats.stone, a, dir, out, BAND_EPS, L - BAND_EPS, podium - 0.9, podium, 0.0, 0.46)
		# Losas por piso y montantes verticales.
		var y := podium
		while y < H - 0.1:
			m.facade_box(mats.trim, a, dir, out, BAND_EPS, L - BAND_EPS, y, y + 0.35, 0.0, 0.2)
			y += float(p.floor_h)
		var nm := maxi(1, int(round(L / float(p.mullion))))
		for k in range(1, nm):
			var tm := float(k) * L / float(nm)
			m.facade_box(mats.trim, a, dir, out, tm - 0.07, tm + 0.07, podium, H, 0.0, 0.14)
		m.facade_box(mats.trim, a, dir, out, 0.0, 0.3, podium, H, 0.0, 0.3)
		m.facade_box(mats.trim, a, dir, out, L - 0.3, L, podium, H, 0.0, 0.3)
	m.cap(mats.roof, poly, H, true)
	# Remate escalonado (sala de máquinas) retranqueado.
	var crown := offset_largest(poly, -float(p.crown_inset))
	if crown.size() >= 3:
		crown = simplify(crown)
		m.walls(mats.trim, crown, H, H + 4.0)
		m.cap(mats.roof, crown, H + 4.0, true)
	return H
