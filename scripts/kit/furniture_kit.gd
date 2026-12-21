extends RefCounted
## Kit de mobiliario urbano: fuente única de la geometría de semáforos, letreros
## de esquina, paraderos RED, luminarias y basureros. La usan los generadores de
## asset-library/street-furniture/fur-* y los sistemas del mundo
## (scripts/world/traffic_light_system.gd, street_sign_system.gd).
##
## Cada pieza es una lista de PARTES (datos): {kind: box|cyl|sphere, medidas, pos,
## rot (grados), mat (clave de MATS), tag}. Se emiten de dos formas:
##   spawn(parent, parts)            → una MeshInstance3D por parte (nodos sueltos,
##                                     como hoy los semáforos y paraderos).
##   append(batch, parts, xform)     → agrega a un lote por material; commit(batch, …)
##                                     crea una malla por material (1 draw call por
##                                     material, como las luminarias y basureros).
## Mismos primitivos y materiales (LP.mat) que la geometría que reemplaza.

const LP := preload("res://scripts/lowpoly.gd")

## [color, jitter, cell] para LP.mat.
const MATS := {
	"signal_pole": ["22252a", 0.35, 0.55],
	"lens_red": ["4a1414", 0.06, 0.8],
	"lens_amber": ["4a3510", 0.06, 0.8],
	"lens_green": ["0f3a1e", 0.06, 0.8],
	"sign_pole": ["22252b", 0.3, 0.55],
	"sign_plate": ["181b20", 0.12, 0.6],
	"sign_border": ["eceee8", 0.08, 0.7],
	"stop_red": ["d62828", 0.12, 0.6],
	"stop_white": ["f4f4f0", 0.08, 0.7],
	"stop_metal": ["8a9096", 0.1, 0.6],
	"stop_glass": ["9fb8c4", 0.04, 1.2],
	"lamp_pole": ["22252b", 0.3, 0.6],
	"bin": ["2d6a4f", 0.15, 0.7],
}


static func material(key: String) -> Material:
	var m: Array = MATS[key]
	return LP.mat(Color(m[0]), m[1], m[2])


# --- Piezas (datos) -----------------------------------------------------------

## Semáforo de Santiago: poste grafito con brazo en voladizo hacia -X, cabeza
## principal (Norte-Sur) en la punta y secundaria (Este-Oeste) en el poste. Cada
## cabeza: caja grafito, tres lentes (rojo, ámbar y verde, oscuros apagados; el
## sistema enciende uno con lens_on()) y una visera sobre cada lente.
## Tags de los lentes: ns_r, ns_y, ns_g, ew_r, ew_y, ew_g.
static func traffic_light_parts() -> Array:
	var parts := [
		{"kind": "cyl", "r_top": 0.09, "r_bot": 0.12, "h": 5.4, "seg": 6, "pos": Vector3(0, 2.7, 0), "mat": "signal_pole"},
		{"kind": "box", "size": Vector3(3.4, 0.12, 0.12), "pos": Vector3(-1.7, 5.2, 0), "mat": "signal_pole"},
	]
	parts.append_array(_signal_head(Vector3(-2.6, 5.0, 0.0), 0.0, "ns"))
	parts.append_array(_signal_head(Vector3(0.0, 3.6, -0.22), 90.0, "ew"))
	return parts


const LENSES := ["lens_red", "lens_amber", "lens_green"]


static func _signal_head(at: Vector3, rot_y: float, tag: String) -> Array:
	var b := Basis(Vector3.UP, deg_to_rad(rot_y))
	var out := [{"kind": "box", "size": Vector3(0.34, 0.96, 0.22), "pos": at, "rot": Vector3(0, rot_y, 0), "mat": "signal_pole"}]
	for k in 3:
		var y := 0.3 - k * 0.3
		# Lente: disco de 6 lados al frente de la caja, y visera inclinada encima.
		out.append({"kind": "cyl", "r_top": 0.09, "r_bot": 0.09, "h": 0.03, "seg": 6, "pos": at + b * Vector3(0, y, 0.12),
				"rot": Vector3(90, rot_y, 0), "mat": LENSES[k], "tag": "%s_%s" % [tag, ["r", "y", "g"][k]]})
		out.append({"kind": "box", "size": Vector3(0.24, 0.02, 0.13), "pos": at + b * Vector3(0, y + 0.11, 0.17),
				"rot": Vector3(-14, rot_y, 0), "mat": "signal_pole"})
	return out


## Material encendido (emisivo) del lente `k` (0 rojo, 1 ámbar, 2 verde).
static func lens_on(k: int) -> Material:
	var key := "on_%d" % k
	if not _lit.has(key):
		var c: Color = [Color("ff2e2e"), Color("ffbe26"), Color("28e066")][k]
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = [2.2, 2.0, 2.0][k]
		_lit[key] = m
	return _lit[key]


static var _lit := {}


## Poste del letrero de esquina (las placas van aparte: street_sign_plate_parts).
static func street_sign_pole_parts() -> Array:
	return [{"kind": "cyl", "r_top": 0.045, "r_bot": 0.055, "h": 3.1, "seg": 6, "pos": Vector3(0, 1.55, 0), "mat": "sign_pole"}]


## Placa de nombre de calle (+X desde el poste) y placa de flecha (-X), en el
## espacio de la placa (girada según la calle).
static func street_sign_plate_parts() -> Array:
	return [
		{"kind": "box", "size": Vector3(1.58, 0.44, 0.045), "pos": Vector3(0.84, 0, 0), "mat": "sign_border"},
		{"kind": "box", "size": Vector3(1.5, 0.36, 0.055), "pos": Vector3(0.84, 0, 0), "mat": "sign_plate"},
		{"kind": "box", "size": Vector3(0.42, 0.42, 0.055), "pos": Vector3(-0.26, 0, 0), "mat": "sign_plate"},
	]


## Paradero RED Metropolitana, frente hacia +Z (la calle). Siempre lleva el
## tótem de parada (poste gris, panel blanco con cabezal rojo) a +X; con `roof`,
## además el refugio: cuatro pilares grises, techo con franja roja al frente,
## vidrio trasero y lateral, y banca. Huella: 3,0 × 1,4 m centrada en el origen.
## Textos (Label3D): bus_stop_labels().
static func bus_stop_parts(roof := false) -> Array:
	var parts := [
		{"kind": "box", "size": Vector3(0.08, 2.1, 0.08), "pos": Vector3(1.85, 1.05, 0.45), "mat": "stop_metal"},
		{"kind": "box", "size": Vector3(0.5, 0.62, 0.05), "pos": Vector3(1.85, 2.2, 0.45), "mat": "stop_white"},
		{"kind": "box", "size": Vector3(0.52, 0.2, 0.06), "pos": Vector3(1.85, 2.6, 0.45), "mat": "stop_red"},
	]
	if not roof:
		return parts
	for x in [-1.42, 1.42]:
		for z in [-0.62, 0.55]:
			parts.append({"kind": "box", "size": Vector3(0.07, 2.4, 0.07), "pos": Vector3(x, 1.2, z), "mat": "stop_metal"})
	parts.append_array([
		{"kind": "box", "size": Vector3(3.2, 0.08, 1.6), "pos": Vector3(0, 2.44, 0.0), "mat": "stop_metal"},
		{"kind": "box", "size": Vector3(3.2, 0.16, 0.04), "pos": Vector3(0, 2.4, 0.81), "mat": "stop_red"},
		{"kind": "box", "size": Vector3(2.8, 1.7, 0.03), "pos": Vector3(0, 1.25, -0.62), "mat": "stop_glass"},
		{"kind": "box", "size": Vector3(0.03, 1.7, 1.1), "pos": Vector3(-1.42, 1.25, -0.04), "mat": "stop_glass"},
		{"kind": "box", "size": Vector3(2.2, 0.06, 0.38), "pos": Vector3(0, 0.46, -0.38), "mat": "stop_metal"},
		{"kind": "box", "size": Vector3(0.05, 0.43, 0.3), "pos": Vector3(-0.95, 0.22, -0.4), "mat": "stop_metal"},
		{"kind": "box", "size": Vector3(0.05, 0.43, 0.3), "pos": Vector3(0.95, 0.22, -0.4), "mat": "stop_metal"},
	])
	return parts


## Textos del paradero: "RED" en el cabezal rojo y los recorridos en el panel.
static func bus_stop_labels(parent: Node3D, routes: String) -> void:
	label(parent, "RED", Vector3(1.85, 2.6, 0.485), 0.0, 26)
	var r := label(parent, routes.replace(" · ", "\n"), Vector3(1.85, 2.18, 0.48), 0.0, 22)
	r.modulate = Color("1d2024")
	r.outline_size = 0


## Luminaria: poste cuadrado y brazo hacia +Z (hacia la calle).
static func street_lamp_parts() -> Array:
	return [
		{"kind": "box", "size": Vector3(0.14, 5.6, 0.14), "pos": Vector3(0, 2.8, 0), "mat": "lamp_pole"},
		{"kind": "box", "size": Vector3(0.25, 0.14, 1.1), "pos": Vector3(0, 5.5, 0.55), "mat": "lamp_pole"},
	]


## Basurero verde de vereda.
static func rubbish_bin_parts() -> Array:
	return [{"kind": "box", "size": Vector3(0.42, 0.85, 0.42), "pos": Vector3(0, 0.42, 0), "mat": "bin"}]


## Letrero de esquina completo bajo `holder`: poste y una placa por calle.
## plates: [{text ("NOMBRE\nnumeración"), oneway (bool), rot_y (radianes: +X a lo
## largo de la calle), y (altura)}]. Texto por ambas caras; flecha → o ↔.
static func street_sign(holder: Node3D, plates: Array) -> void:
	spawn(holder, street_sign_pole_parts())
	for pl in plates:
		var plate := Node3D.new()
		plate.position = Vector3(0, float(pl.y), 0)
		plate.rotation.y = float(pl.rot_y)
		holder.add_child(plate)
		spawn(plate, street_sign_plate_parts())
		var one: bool = pl.get("oneway", false)
		label(plate, pl.text, Vector3(0.84, 0.0, 0.032), 0.0, 22)
		label(plate, pl.text, Vector3(0.84, 0.0, -0.032), 180.0, 22)
		label(plate, "→" if one else "↔", Vector3(-0.26, 0.0, 0.032), 0.0, 38)
		label(plate, "←" if one else "↔", Vector3(-0.26, 0.0, -0.032), 180.0, 38)


# --- Emisión ----------------------------------------------------------------------

## Una MeshInstance3D por parte bajo `parent`. Devuelve {tag: MeshInstance3D}.
static func spawn(parent: Node3D, parts: Array) -> Dictionary:
	var tagged := {}
	for p in parts:
		var mi := LP.mesh(parent, _mesh(p), p.pos, material(p.mat), p.get("rot", Vector3.ZERO))
		if p.has("tag"):
			tagged[p.tag] = mi
	return tagged


## Agrega las partes, transformadas por `xform`, al lote (un SurfaceTool por material).
static func append(batch: Dictionary, parts: Array, xform := Transform3D.IDENTITY) -> void:
	for p in parts:
		if not batch.has(p.mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			batch[p.mat] = st
		var local := Transform3D(Basis.from_euler((p.get("rot", Vector3.ZERO) as Vector3) * PI / 180.0), p.pos)
		(batch[p.mat] as SurfaceTool).append_from(_mesh(p), 0, xform * local)


## Una MeshInstance3D por material del lote, con nombre `names[mat]` (o la clave).
static func commit(batch: Dictionary, parent: Node3D, names := {}) -> void:
	for key in batch:
		var mesh: ArrayMesh = (batch[key] as SurfaceTool).commit()
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = names.get(key, key)
		mi.mesh = mesh
		mi.material_override = material(key)
		parent.add_child(mi)


## Texto de letreros y paraderos (Label3D, visible hasta 75 m).
static func label(parent: Node3D, txt: String, pos: Vector3, rot_y_deg := 0.0, font_sz := 24) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.position = pos
	lbl.rotation_degrees.y = rot_y_deg
	lbl.pixel_size = 0.0038
	lbl.font_size = font_sz
	lbl.modulate = Color.WHITE
	lbl.outline_size = 3
	lbl.outline_modulate = Color(0, 0, 0, 0.85)
	lbl.no_depth_test = false
	lbl.visibility_range_end = 75.0
	lbl.visibility_range_end_margin = 10.0
	parent.add_child(lbl)
	return lbl


static var _meshes := {}


## Primitivo de una parte (compartido entre partes iguales).
static func _mesh(p: Dictionary) -> Mesh:
	var key := str([p.kind, p.get("size"), p.get("r_top"), p.get("r_bot"), p.get("h"), p.get("r"), p.get("seg"), p.get("rings")])
	if _meshes.has(key):
		return _meshes[key]
	var m: PrimitiveMesh
	match String(p.kind):
		"box":
			m = BoxMesh.new()
			(m as BoxMesh).size = p.size
		"cyl":
			m = CylinderMesh.new()
			(m as CylinderMesh).top_radius = p.r_top
			(m as CylinderMesh).bottom_radius = p.r_bot
			(m as CylinderMesh).height = p.h
			(m as CylinderMesh).radial_segments = p.seg
			(m as CylinderMesh).rings = 0 # sin anillos intermedios: con facetas planas se ve igual
		"sphere":
			m = SphereMesh.new()
			(m as SphereMesh).radius = p.r
			(m as SphereMesh).height = float(p.r) * 2.0
			(m as SphereMesh).radial_segments = p.seg
			(m as SphereMesh).rings = p.rings
	_meshes[key] = m
	return m
