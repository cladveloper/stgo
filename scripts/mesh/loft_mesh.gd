extends PrimitiveMesh
## Malla "loft": une secciones transversales (anillos superelípticos) en una
## superficie continua. Es la primitiva base del pipeline de arte: torsos,
## extremidades, cabezas, carrocerías y props. Como es un PrimitiveMesh funciona
## con Rig.part / Rig.skinned_mesh y con LP.mesh.
##
## Cada anillo es un Dictionary:
##   p: Vector3 centro.  w: semiancho (x).  wt: semiancho del lado u (default w).
##   u / d: extensión hacia el lado positivo / negativo del plano de la sección.
##   e: exponente superelíptico (2 = elipse, 3–6 = rectángulo redondeado).
##   shade: tono del anillo (ver "Color").  col: Color propio del anillo (opcional).
##   jag: irregularidad propia (-1 = usar la de la malla).  arc: Vector2 propio.
##   bx / by: ejes del plano del anillo (sweep); usar con axis "z".
## axis "y": el anillo vive en el plano XZ (u = hacia +Z/frente, d = hacia -Z).
## axis "z": el anillo vive en el plano XY (u = hacia +Y, d = hacia -Y).
##
## Color (se guarda en el color de vértice; el material lo usa como albedo):
## - Sin `tones`: gris = shade (multiplica el color del material).
## - Con `tones` [oscuro, medio, claro]: shade 0 → oscuro, 1 → medio, 2 → claro.
## - Si los anillos traen `col`, ese color reemplaza a `tones` y shade lo aclara u
##   oscurece (1 = tal cual). Sirve para pintura de dos tonos (vehículos).
## Sobre eso se suman `paint` (variación por cara), `top_light` / `under_dark`
## (luz pintada según la normal) y `wear` (desgaste en caras frontales).
##
## Además escribe en UV2.x el índice del anillo de cada vértice, para que
## Rig.skinned_mesh pueda mezclar pesos por anillo (codos, rodillas).

@export var rings: Array = []
@export var segments := 8
@export var axis := "y"
@export var cap_start := true
@export var cap_end := true
## Invierte la orientación de las caras.
@export var invert := false
## Sección abierta: ángulos [desde, hasta] en radianes (0 = +X, PI/2 = lado u).
## Con arco abierto no hay tapas. `double` emite ambas caras.
@export var arc := Vector2(0.0, TAU)
@export var double := false
## Normales suavizadas entre caras vecinas. Las tapas siguen planas.
@export var smooth := false

@export_group("Facetas y color pintado")
## Irregularidad radial de cada vértice (fracción del radio).
@export var jag := 0.0
@export var seed := 1
@export var tones: Array = []
## Manchas: variación aleatoria de shade por cara.
@export var paint := 0.0
## Luz pintada: suma a shade según la normal mira arriba (top) o abajo (under).
@export var top_light := 0.0
@export var under_dark := 0.0
## Shade fijo de las tapas (bocas de mangas, uniones). Negativo = el del anillo.
@export var cap_shade := -1.0
## Grosor (m) para secciones abiertas: agrega forro interior y cantos.
@export var thickness := 0.0
## Shade del forro interior.
@export var inner_shade := 0.25

@export_group("Suciedad")
## Mugre pintada (0–1): las caras bajas se tiñen de `grime_color`, más cerca del
## suelo (y = 0 del loft) y con manchas al azar; se desvanece en `grime_height`.
@export var grime := 0.0
@export var grime_color := Color("6a5a48")
@export var grime_height := 0.9


func _hash(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663) ^ (seed * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


func _ring_points(r: Dictionary, k := 0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var p: Vector3 = r.get("p", Vector3.ZERO)
	var w: float = r.get("w", 0.1)
	var wt: float = r.get("wt", w)
	var u: float = r.get("u", w)
	var d: float = r.get("d", u)
	var e: float = r.get("e", 2.0)
	var ra: Vector2 = r.get("arc", arc)
	var jg: float = r.get("jag", jag)
	if jg < 0.0:
		jg = jag
	for i in _count():
		var a := lerpf(ra.x, ra.y, float(i) / segments)
		var cs := cos(a)
		var sn := sin(a)
		var px := signf(cs) * pow(absf(cs), 2.0 / e)
		var py := signf(sn) * pow(absf(sn), 2.0 / e)
		var x := px * (lerpf(w, wt, py) if py > 0.0 else w)
		var y := py * (u if py > 0.0 else d)
		if jg > 0.0:
			var f := 1.0 + (_hash(k, i % segments) - 0.5) * 2.0 * jg
			x *= f
			y *= f
		if r.has("bx"):
			pts.append(p + (r.bx as Vector3) * x + (r.by as Vector3) * y)
		elif axis == "y":
			pts.append(p + Vector3(x, 0, y))
		else:
			pts.append(p + Vector3(x, y, 0))
	return pts


func _closed() -> bool:
	return is_equal_approx(arc.y - arc.x, TAU)


func _count() -> int:
	return segments if _closed() else segments + 1


func _create_mesh_array() -> Array:
	var all := []
	for k in rings.size():
		all.append(_ring_points(rings[k], k))
	var n_ring := _count()
	# Triángulos como sopa. Por vértice: posición, id de grilla (anillo*n + i; -1 tapa,
	# -2 canto, -3 forro) y anillo (para shade, col y pesos).
	var verts := PackedVector3Array()
	var gid := PackedInt32Array()
	var rid := PackedInt32Array()
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ga: int, gb: int, gc: int, ra: int, rb: int, rc: int) -> void:
		verts.append_array([a, b, c])
		gid.append_array([ga, gb, gc])
		rid.append_array([ra, rb, rc])
	for k in all.size() - 1:
		var r0: PackedVector3Array = all[k]
		var r1: PackedVector3Array = all[k + 1]
		for i in segments:
			var j := (i + 1) % n_ring
			var a := k * n_ring
			var b := (k + 1) * n_ring
			tri.call(r0[i], r1[i], r1[j], a + i, b + i, b + j, k, k + 1, k + 1)
			tri.call(r0[i], r1[j], r0[j], a + i, b + j, a + j, k, k + 1, k)
	if thickness > 0.0 and not _closed():
		var inner := []
		for k in rings.size():
			var ri: Dictionary = rings[k].duplicate()
			for key in ["w", "u", "d"]:
				ri[key] = maxf(float(ri.get(key, ri.get("w", 0.1))) - thickness, 0.002)
			ri["wt"] = maxf(float(ri.get("wt", ri.w)) - thickness, 0.002)
			inner.append(_ring_points(ri, k))
		for k in all.size() - 1:
			var o0: PackedVector3Array = all[k]
			var o1: PackedVector3Array = all[k + 1]
			var i0: PackedVector3Array = inner[k]
			var i1: PackedVector3Array = inner[k + 1]
			for i in segments:
				tri.call(i0[i], i1[i + 1], i1[i], -3, -3, -3, k, k + 1, k + 1)
				tri.call(i0[i], i0[i + 1], i1[i + 1], -3, -3, -3, k, k, k + 1)
			# Cantos laterales (doble cara).
			for e in [0, segments]:
				tri.call(o0[e], o1[e], i1[e], -2, -2, -2, k, k + 1, k + 1)
				tri.call(o0[e], i1[e], i0[e], -2, -2, -2, k, k + 1, k)
				tri.call(o0[e], i1[e], o1[e], -2, -2, -2, k, k + 1, k + 1)
				tri.call(o0[e], i0[e], i1[e], -2, -2, -2, k, k, k + 1)
		# Cantos de los extremos (doble cara).
		for k in [0, all.size() - 1]:
			var o: PackedVector3Array = all[k]
			var n: PackedVector3Array = inner[k]
			for i in segments:
				tri.call(o[i], o[i + 1], n[i + 1], -2, -2, -2, k, k, k)
				tri.call(o[i], n[i + 1], n[i], -2, -2, -2, k, k, k)
				tri.call(o[i], n[i + 1], o[i + 1], -2, -2, -2, k, k, k)
				tri.call(o[i], n[i], n[i + 1], -2, -2, -2, k, k, k)
	if cap_start and _closed() and all.size() > 0:
		var c0: Vector3 = rings[0].get("p", Vector3.ZERO)
		var r0: PackedVector3Array = all[0]
		for i in segments:
			tri.call(c0, r0[i], r0[(i + 1) % segments], -1, -1, -1, 0, 0, 0)
	if cap_end and _closed() and all.size() > 0:
		var last := rings.size() - 1
		var c1: Vector3 = rings[last].get("p", Vector3.ZERO)
		var r1: PackedVector3Array = all[last]
		for i in segments:
			tri.call(c1, r1[(i + 1) % segments], r1[i], -1, -1, -1, last, last, last)
	# Godot toma como frente las caras en sentido horario; con el eje "y" los
	# anillos giran al revés que con "z", así que ahí se invierte el orden.
	var flip := (axis == "y") != invert
	var face := PackedVector3Array()
	face.resize(verts.size() / 3)
	var acc := PackedVector3Array()
	acc.resize(all.size() * n_ring)
	for t in range(0, verts.size(), 3):
		if flip:
			var tmp := verts[t + 1]
			verts[t + 1] = verts[t + 2]
			verts[t + 2] = tmp
			var tg := gid[t + 1]
			gid[t + 1] = gid[t + 2]
			gid[t + 2] = tg
			var tr := rid[t + 1]
			rid[t + 1] = rid[t + 2]
			rid[t + 2] = tr
		var n := (verts[t + 2] - verts[t]).cross(verts[t + 1] - verts[t]).normalized()
		face[t / 3] = n
		for q in 3:
			if gid[t + q] >= 0:
				acc[gid[t + q]] += n
	var shades := PackedFloat32Array()
	var wears := PackedFloat32Array()
	var has_col := false
	for r in rings:
		shades.append(r.get("shade", 1.0))
		wears.append(r.get("wear", 0.0))
		has_col = has_col or r.has("col")
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv2 := PackedVector2Array()
	for t in verts.size():
		var f := t / 3
		var fn := face[f]
		var n := fn
		if smooth and gid[t] >= 0 and acc[gid[t]].length() > 0.0001:
			n = acc[gid[t]].normalized()
		normals.append(n)
		uv2.append(Vector2(rid[t], 0))
		var ra := rid[f * 3]
		var rb := rid[f * 3 + 1]
		var rc := rid[f * 3 + 2]
		var sh := (shades[ra] + shades[rb] + shades[rc]) / 3.0
		if tones.is_empty() and not has_col:
			colors.append(Color(sh, sh, sh))
			continue
		if gid[t] == -3:
			sh = inner_shade + (_hash(f, 5) - 0.5) * paint
		elif gid[t] == -1 and cap_shade >= 0.0:
			sh = cap_shade
		else:
			sh += (_hash(f, 7) - 0.5) * 2.0 * paint
			sh += top_light * maxf(fn.y, 0.0) - under_dark * maxf(-fn.y, 0.0)
			sh += (wears[ra] + wears[rb] + wears[rc]) / 3.0 * maxf(fn.z, 0.0)
		var out: Color
		if has_col:
			var base: Color = rings[mini(ra, mini(rb, rc))].get("col", Color.WHITE)
			var k := clampf(0.45 + 0.55 * sh, 0.0, 1.35)
			out = Color(base.r * k, base.g * k, base.b * k)
		else:
			out = _tone(sh)
		if grime > 0.0 and gid[t] != -3:
			var cy := (verts[f * 3].y + verts[f * 3 + 1].y + verts[f * 3 + 2].y) / 3.0
			var low := clampf(1.0 - cy / grime_height, 0.0, 1.0)
			var g := grime * (low * (0.55 + 0.45 * _hash(f, 11)) + 0.12 * _hash(f, 13))
			out = out.lerp(grime_color, clampf(g, 0.0, 0.8))
		colors.append(out)
	if double:
		var n0 := verts.size()
		for t in range(0, n0, 3):
			for q in [0, 2, 1]:
				verts.append(verts[t + q])
				normals.append(-normals[t + q])
				colors.append(colors[t + q])
				uv2.append(uv2[t + q])
	var idx := PackedInt32Array()
	idx.resize(verts.size())
	for t in verts.size():
		idx[t] = t
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


func _tone(sh: float) -> Color:
	var dark: Color = tones[0]
	var mid: Color = tones[1] if tones.size() > 1 else dark
	var light: Color = tones[2] if tones.size() > 2 else mid
	if sh <= 1.0:
		return dark.lerp(mid, clampf(sh, 0.0, 1.0))
	return mid.lerp(light, clampf(sh - 1.0, 0.0, 1.0))
