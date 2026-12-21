extends RefCounted
## Atajos para construir mallas loft (ver loft_mesh.gd).

const LoftMesh := preload("res://scripts/mesh/loft_mesh.gd")


## Anillo de sección. w = semiancho; u/d = extensión adelante/atrás (eje y) o
## arriba/abajo (eje z); e = exponente superelíptico; wt = semiancho del lado u.
static func ring(p: Vector3, w: float, u := -1.0, d := -1.0, e := 2.0, wt := -1.0, shade := 1.0) -> Dictionary:
	var uu := w if u < 0.0 else u
	return {"p": p, "w": w, "u": uu, "d": uu if d < 0.0 else d, "e": e, "wt": w if wt < 0.0 else wt, "shade": shade}


static func loft(rings: Array, segments := 8, axis := "y", caps := true) -> PrimitiveMesh:
	var m := LoftMesh.new()
	m.rings = rings
	m.segments = segments
	m.axis = axis
	m.cap_start = caps
	m.cap_end = caps
	return m


## Loft abierto de doble cara (capucha, faldón, visera). arc en radianes.
static func shell(rings: Array, arc: Vector2, segments := 8, axis := "y", smooth := false) -> PrimitiveMesh:
	var m := LoftMesh.new()
	m.smooth = smooth
	m.rings = rings
	m.segments = segments
	m.axis = axis
	m.arc = arc
	m.double = true
	return m


## Tubo por una lista de [punto, radio] (eje y; para extremidades casi verticales).
static func tube(points: Array, segments := 7, depth := 1.0) -> PrimitiveMesh:
	var rings := []
	for pr in points:
		rings.append(ring(pr[0], pr[1], pr[1] * depth))
	return loft(rings, segments)


static var _cloth_cache := {}


## Material mate para tela, piel y pelo de personajes: sombreado suave,
## roughness alto, sin metal; el color de vértice (shade) oscurece pliegues.
static func cloth(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), roughness]
	if _cloth_cache.has(key):
		return _cloth_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.0
	m.metallic_specular = 0.3
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	_cloth_cache[key] = m
	return m


## Variante suave de loft() (normales suavizadas).
static func soft(rings: Array, segments := 10, axis := "y", caps := true) -> PrimitiveMesh:
	var m := LoftMesh.new()
	m.rings = rings
	m.segments = segments
	m.axis = axis
	m.cap_start = caps
	m.cap_end = caps
	m.smooth = true
	return m


## Tubo suave por [punto, radio] o [punto, radio, shade].
static func soft_tube(points: Array, segments := 9, depth := 1.0) -> PrimitiveMesh:
	var rings := []
	for pr in points:
		var r := ring(pr[0], pr[1], pr[1] * depth)
		if pr.size() > 2:
			r["shade"] = pr[2]
		rings.append(r)
	return soft(rings, segments)


## Superficie abierta de una cara (suave). inside = true la orienta hacia
## adentro (forro de capucha); combinar ambas con materiales distintos.
static func sheet(rings: Array, arc: Vector2, segments := 12, inside := false) -> PrimitiveMesh:
	var m := LoftMesh.new()
	m.rings = rings
	m.segments = segments
	m.arc = arc
	m.invert = inside
	m.smooth = true
	return m


## Tubo suave orientado de `a` a `b` (codos flexionados, bordes curvos).
## prof: lista de [t 0–1, radio] o [t, radio, shade]. Devuelve {mesh, pos, rot}
## para BP.add(parts, d.mesh, hueso, d.pos, mat, Vector3.ONE, d.rot).
## opts: si trae "tones" el tubo es facetado y pintado (ver facet()).
static func segment(a: Vector3, b: Vector3, prof: Array, segments := 8, depth := 1.0, opts := {}) -> Dictionary:
	var dir := b - a
	var length := dir.length()
	var rings := []
	for pr in prof:
		var r := ring(Vector3(0, 0, float(pr[0]) * length), pr[1], float(pr[1]) * depth)
		if pr.size() > 2:
			r["shade"] = pr[2]
		rings.append(r)
	var n := dir / length
	var up := Vector3.UP if absf(n.y) < 0.95 else Vector3.FORWARD
	var basis := Basis.looking_at(-n, up)
	var mesh: PrimitiveMesh = facet(rings, segments, opts.tones, opts.merged({"axis": "z"})) if opts.has("tones") \
			else soft(rings, segments, "z")
	return {"mesh": mesh, "pos": a, "rot": basis.get_euler() * 180.0 / PI}


## Tubo suave continuo a lo largo de una polilínea (bordes curvos, asas).
## radius: número o Array con un radio por punto.
static func sweep(points: Array, radius, segments := 6, caps := true, opts := {}) -> PrimitiveMesh:
	var radii := []
	for i in points.size():
		radii.append(radius[i] if radius is Array else radius)
	var rings := sweep_rings(points, radii)
	for r in rings:
		r.erase("jag")
	if opts.has("tones"):
		return facet(rings, segments, opts.tones, opts.merged({"axis": "z", "caps": caps}))
	return soft(rings, segments, "z", caps)



static var _painted: StandardMaterial3D


## Material único para todo lo pintado con color de vértice (facet): blanco,
## mate, sin metal. Todas las piezas pintadas de un personaje caen en una sola
## superficie (un draw call).
static func painted() -> StandardMaterial3D:
	if _painted == null:
		_painted = StandardMaterial3D.new()
		_painted.albedo_color = Color.WHITE
		_painted.roughness = 0.9
		_painted.metallic = 0.0
		_painted.metallic_specular = 0.25
		_painted.vertex_color_use_as_albedo = true
		_painted.vertex_color_is_srgb = true # los tonos se definen en sRGB
	return _painted


## Loft facetado (normales planas) con pintura por cara.
## tones: [oscuro, medio, claro]. opts: axis, segments ya va aparte, jag, seed,
## paint, top_light, under_dark, caps (o cap_start / cap_end), arc, inside.
## En uniones, la pieza de abajo envuelve a la de arriba: la de arriba cierra
## su extremo (queda adentro) y la de abajo deja abierto el suyo.
static func facet(rings: Array, segments: int, tones: Array, opts := {}) -> PrimitiveMesh:
	var m := LoftMesh.new()
	m.rings = rings
	m.segments = segments
	m.axis = opts.get("axis", "y")
	m.tones = tones
	m.jag = opts.get("jag", 0.0)
	m.seed = opts.get("seed", 1)
	m.paint = opts.get("paint", 0.12)
	m.top_light = opts.get("top_light", 0.35)
	m.under_dark = opts.get("under_dark", 0.35)
	m.cap_start = opts.get("cap_start", opts.get("caps", true))
	m.cap_end = opts.get("cap_end", opts.get("caps", true))
	m.arc = opts.get("arc", Vector2(0.0, TAU))
	m.invert = opts.get("inside", false)
	m.cap_shade = opts.get("cap_shade", 0.15)
	m.thickness = opts.get("thickness", 0.0)
	m.inner_shade = opts.get("inner_shade", 0.25)
	m.grime = opts.get("grime", 0.0)
	m.grime_height = opts.get("grime_height", 0.9)
	m.smooth = opts.get("smooth", false)
	return m


## Anillos de un sweep (marcos orientados) para partirlo en varios huesos con
## un anillo compartido exacto en cada unión (codo, rodilla).
static func sweep_rings(points: Array, radii: Array, shades := []) -> Array:
	# Marcos por transporte paralelo: cada anillo hereda la orientación del
	# anterior (sin giros bruscos cuando la dirección pasa de vertical a inclinada).
	var rings := []
	var bx := Vector3.ZERO
	for i in points.size():
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[mini(i + 1, points.size() - 1)]
		var t := (b - a).normalized()
		if i == 0:
			var ref := Vector3.UP if absf(t.y) < 0.95 else Vector3.FORWARD
			bx = ref.cross(t).normalized()
		else:
			bx = (bx - t * bx.dot(t)).normalized()
		var by := t.cross(bx)
		var r: float = radii[i]
		rings.append({"p": points[i], "w": r, "wt": r, "u": r, "d": r, "e": 2.0, "bx": bx, "by": by,
				"shade": shades[i] if i < shades.size() else 1.0, "jag": 0.0 if i == 0 or i == points.size() - 1 else -1.0})
	return rings
