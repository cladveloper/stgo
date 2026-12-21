extends RefCounted
## Base común de los kits de personajes y vehículos (ver docs/MODELING_GUIDELINES.md).
## Todo se construye con lofts facetados (scripts/mesh/loft_mesh.gd) pintados por
## color de vértice sobre UN material (MK.painted()): colores planos con un
## degradado suave por pieza, sin texturas.
##
## Un "contexto" `c` es un Dictionary con:
##   parts: piezas acumuladas ({mesh, bone, xform, material, ring_bones})
##   spec:  la ficha del asset
## Las piezas se convierten en malla con Rig.skinned_mesh (personajes) o con
## static_mesh() (vehículos y props).

const MK := preload("res://scripts/mesh/mesh_kit.gd")

## Pintura estándar: facetas limpias, variación mínima y luz pintada suave.
const PAINT := {"jag": 0.0, "paint": 0.03, "top_light": 0.22, "under_dark": 0.3, "cap_shade": 0.5}
## Pintura plana (detalles: ojos, líneas, letreros).
const FLAT := {"jag": 0.0, "paint": 0.0, "top_light": 0.0, "under_dark": 0.0, "cap_shade": 1.0}


static func ctx(spec: Dictionary) -> Dictionary:
	return {"spec": spec, "parts": [], "mat": MK.painted()}


## Color desde "#rrggbb", Color o null (→ fallback).
static func col(v, fallback := Color.WHITE) -> Color:
	if v is Color:
		return v
	if v is String and v != "":
		return Color(v)
	return fallback


## Tríada [oscuro, medio, claro] de un color: el degradado de cada pieza.
## Los colores oscuros (cuero, pantalón negro) reciben un claro más marcado para
## que sus facetas se sigan leyendo.
static func tones(c: Color) -> Array:
	var lum := c.get_luminance()
	return [c.darkened(0.42), c, c.lightened(0.14 + (1.0 - lum) * 0.16)]


## Mezcla profunda de fichas: los Dictionary anidados se combinan, lo demás se pisa.
static func merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k in over:
		if out.has(k) and out[k] is Dictionary and over[k] is Dictionary:
			out[k] = merge(out[k], over[k])
		else:
			out[k] = over[k]
	return out


## Anillo de loft. `extra`: e, wt, jag, arc, col…
static func r(p: Vector3, w: float, u: float, d: float, shade := 1.0, extra := {}) -> Dictionary:
	return MK.ring(p, w, u, d, float(extra.get("e", 2.0)), float(extra.get("wt", -1.0)), shade).merged(extra, true)


## Anillo con color propio (lofts de varios colores: manga + piel, pintura bicolor).
static func rc(p: Vector3, w: float, u: float, d: float, color: Color, shade := 1.0, extra := {}) -> Dictionary:
	var out := r(p, w, u, d, shade, extra)
	out["col"] = color
	return out


## Pide un hueso dinámico "Dyn_<name>" (pelo, mechones): cuelga de `parent`, va de
## `origin` a `tip` (posiciones del modelo) y se simula en bone_dynamics.gd.
## Devuelve el nombre del hueso para usarlo en las piezas. opts: stiffness,
## damping, gravity, limit.
static func dyn(c: Dictionary, name: String, parent: String, origin: Vector3, tip: Vector3, opts := {}) -> String:
	var bone := "Dyn_" + name
	c.dyn.append({"name": bone, "parent": parent, "origin": origin, "tip": tip}.merged(opts, true))
	return bone


static func add(c: Dictionary, mesh: PrimitiveMesh, bone := "", ring_bones := [], xform := Transform3D.IDENTITY,
		material: Material = null) -> void:
	c.parts.append({"mesh": mesh, "bone": bone, "xform": xform, "material": material if material else c.mat,
			"ring_bones": ring_bones})


## Loft facetado. `color` = Color (un solo color con degradado) o null (los
## anillos traen `col`). opts: segments ya va aparte; axis, arc, thickness, caps…
static func loft(c: Dictionary, bone: String, rings: Array, segments: int, color = null, opts := {},
		ring_bones := []) -> void:
	var o := PAINT.merged(opts, true)
	var t: Array = tones(color) if color is Color else []
	add(c, MK.facet(rings, segments, t, o), bone, ring_bones, Transform3D.IDENTITY, opts.get("material"))


## Pieza orientada de `a` a `b` (barras, discos, conos, mechones). prof: [t, radio]
## o [t, radio, shade]; depth = achatado de la sección.
static func seg(c: Dictionary, bone: String, a: Vector3, b: Vector3, prof: Array, segments: int, depth: float,
		color: Color, opts := {}) -> void:
	var o := PAINT.merged(opts, true)
	o["tones"] = tones(color)
	var s := MK.segment(a, b, prof, segments, depth, o)
	add(c, s.mesh, bone, [], Transform3D(Basis.from_euler((s.rot as Vector3) * PI / 180.0), s.pos), opts.get("material"))


## Disco o placa plana centrada en `p` mirando hacia `normal` (ojos, insignias).
static func disc(c: Dictionary, bone: String, p: Vector3, normal: Vector3, radius: float, depth: float, color: Color,
		segments := 8, thick := 0.012, opts := {}) -> void:
	var n := normal.normalized()
	seg(c, bone, p - n * thick * 0.5, p + n * thick * 0.5, [[0.0, radius], [1.0, radius * 0.96]], segments, depth, color,
			FLAT.merged(opts, true))


## Tubo continuo por una polilínea (bordes, asas, colas, barras). `ring_bones`
## (opcional): un hueso o [A, B, peso de B] por punto, como en loft().
static func sweep(c: Dictionary, bone: String, points: Array, radius, segments: int, color: Color, opts := {},
		ring_bones := []) -> void:
	var o := PAINT.merged(opts, true)
	o["tones"] = tones(color)
	add(c, MK.sweep(points, radius, segments, true, o), bone, ring_bones, Transform3D.IDENTITY, opts.get("material"))


## Caja facetada con degradado (paneles, letreros, parachoques).
static func box(c: Dictionary, bone: String, center: Vector3, size: Vector3, color: Color, opts := {}) -> void:
	var h := size * 0.5
	var e: float = opts.get("e", 6.0)
	loft(c, bone, [r(center + Vector3(0, -h.y, 0), h.x, h.z, h.z, 0.85, {"e": e}),
			r(center + Vector3(0, h.y, 0), h.x, h.z, h.z, 1.05, {"e": e})], int(opts.get("segments", 4 if e >= 6.0 else 8)),
			color, {"cap_shade": 1.0}.merged(opts, true))


## Malla estática a partir de piezas (una superficie por material).
static func static_mesh(parts: Array, mesh_name := "Body") -> MeshInstance3D:
	var groups := {}
	var order := []
	for p in parts:
		if not groups.has(p.material):
			groups[p.material] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(),
					"i": PackedInt32Array()}
			order.append(p.material)
		var g: Dictionary = groups[p.material]
		var arr: Array = (p.mesh as PrimitiveMesh).get_mesh_arrays()
		var xf: Transform3D = p.xform
		var base: int = g.v.size()
		for v in arr[Mesh.ARRAY_VERTEX]:
			g.v.append(xf * v)
		for n in arr[Mesh.ARRAY_NORMAL]:
			g.n.append((xf.basis * n).normalized())
		var cols = arr[Mesh.ARRAY_COLOR]
		if cols is PackedColorArray and cols.size() == arr[Mesh.ARRAY_VERTEX].size():
			g.c.append_array(cols)
		else:
			for k in arr[Mesh.ARRAY_VERTEX].size():
				g.c.append(Color.WHITE)
		for i in arr[Mesh.ARRAY_INDEX]:
			g.i.append(base + i)
	var mesh := ArrayMesh.new()
	for m in order:
		var g: Dictionary = groups[m]
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = g.v
		out[Mesh.ARRAY_NORMAL] = g.n
		out[Mesh.ARRAY_COLOR] = g.c
		out[Mesh.ARRAY_INDEX] = g.i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = mesh
	return mi


static var _emissive := {}


## Material emisivo cacheado (ojos que brillan, focos, balizas).
static func emissive(color: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), energy]
	if not _emissive.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		m.roughness = 0.4
		_emissive[key] = m
	return _emissive[key]
