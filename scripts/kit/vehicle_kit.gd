extends RefCounted
## Kit de vehículos: construye autos, camionetas, cupés y buses a partir de una
## FICHA con medidas reales (metros). Todos los vehículos del juego salen de aquí
## y cumplen el contrato del sistema de conducción (docs/VEHICLE_PIPELINE.md):
##   - origen en el suelo, centro entre ejes; frente +Z; conductor a la izquierda (+X)
##   - nodos Wheel_FL/FR/RL/RR con hijo "Spin" (más WheelExtra_* en buses articulados)
##   - nodos "Headlights" y "BrakeLights" (MeshInstance3D con un material emisivo
##     compartido en material_override) y, en patrullas, "Lightbar"
##   - buses articulados: nodo "Trailer" con origen en la rótula; contiene el
##     cuerpo trasero, sus ruedas (WheelExtra_*), rótulos y BrakeLights
##   - sin colisiones (las crea vehicle.gd con `collision_boxes(spec)`)
##
## Carrocería = loft a lo largo de Z por estaciones (parachoques, capó, cintura,
## maleta); pintura por zonas (bicolor); cabina de vidrio translúcido con techo y
## pilares; ruedas, luces, espejos, patente y señalética (Label3D) son componentes.
## Las fichas viven en scripts/kit/vehicle_catalog.gd.

const KC := preload("res://scripts/kit/kit_common.gd")

const DARK := Color("1c1e22")
const CHROME := Color("c3c7cd")
const BUS_GLASS := Color("27323c")

const DEFAULTS := {
	"name": "Vehiculo", "kind": "car",
	"width": 1.75, "wheel_radius": 0.31, "wheelbase": 2.6, "track": 1.5, "front_overhang": 0.88, "rear_overhang": 0.95,
	"clearance": 0.2, "bumper_y": 0.56, "hood_front_y": 0.82, "hood_rear_y": 0.96, "belt_y": 0.98, "deck_y": 0.96, "roof_y": 1.46,
	# Cabina: base del parabrisas, inicio y fin del techo, base de la luneta (z).
	"ws_base_z": 0.72, "roof_front_z": 0.1, "roof_rear_z": -0.95, "rw_base_z": -1.55, "roof_width": 0.78, "boxy": 4.5,
	"paint": {"body": "#2f6f8f", "roof": "", "zones": [], "stripe": "", "trim": "#1c1e22"},
	"rim": "hubcap", "rim_color": "#b4b8be", "tire_width": 0.22,
	"doors": 4, "seat": [0.36, 0.3, -0.25], "features": [], "plate": "BJ·DY·42", "labels": [],
	# Frente: "bars" (parrilla con barras cromadas) | "intake" (toma ancha oscura, deportivos).
	"grille": "bars",
	# Escapes: x relativo al semiancho de cada tubo (ninguno con "ev_grille").
	"exhausts": [-0.55],
	# Acabado contemporáneo (2026): carrocería suave con más segmentos y hombros,
	# pintura con barniz, vidrios tintados, pilares gruesos, llantas de perfil bajo.
	"modern": false,
	# Suciedad urbana pintada en la parte baja (0 = recién lavado, 1 = muy sucio).
	"dirt": 0.15,
	"headlight": [0.6, 0.72, 0.3, 0.11], "taillight": [0.6, 0.78, 0.3, 0.12],
}

static var _glass: StandardMaterial3D
static var _paint_gloss: StandardMaterial3D


static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.16, 0.22, 0.27, 0.5)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.15
		_glass.metallic_specular = 0.8
	return _glass


## Pintura con barniz: colores por vértice, brillo y algo de metalizado.
static func paint_gloss() -> StandardMaterial3D:
	if _paint_gloss == null:
		_paint_gloss = StandardMaterial3D.new()
		_paint_gloss.albedo_color = Color.WHITE
		_paint_gloss.vertex_color_use_as_albedo = true
		_paint_gloss.vertex_color_is_srgb = true
		_paint_gloss.roughness = 0.3
		_paint_gloss.metallic = 0.2
		_paint_gloss.metallic_specular = 0.7
		_paint_gloss.clearcoat_enabled = true
		_paint_gloss.clearcoat = 0.6
		_paint_gloss.clearcoat_roughness = 0.15
	return _paint_gloss


static func spec_of(spec: Dictionary) -> Dictionary:
	return KC.merge(DEFAULTS, spec)


static func build(spec := {}) -> Node3D:
	var s := spec_of(spec)
	var root := Node3D.new()
	root.name = String(s.name)
	var c := KC.ctx(s)
	if s.kind == "bus":
		_bus(c, root)
	else:
		_car_body(c)
		_car_cabin(c)
		_car_details(c, root)
	var joint := joint_z(s)
	var front_parts: Array = c.parts
	var trailer_parts := []
	if not is_nan(joint):
		# Articulado: todo lo que queda detrás de la rótula va al nodo "Trailer".
		front_parts = []
		for p in c.parts:
			var box: AABB = (p.xform as Transform3D) * (p.mesh as PrimitiveMesh).get_aabb()
			(trailer_parts if box.get_center().z < joint - 0.05 else front_parts).append(p)
	root.add_child(KC.static_mesh(front_parts, "Body"))
	root.move_child(root.get_node("Body"), 0)
	_wheels(root, s)
	_labels(root, s)
	if not is_nan(joint):
		var trailer := Node3D.new()
		trailer.name = "Trailer"
		trailer.position = Vector3(0, 0, joint)
		root.add_child(trailer)
		var body := KC.static_mesh(trailer_parts, "TrailerBody")
		body.position = -trailer.position
		trailer.add_child(body)
		for child in root.get_children():
			var n := child as Node3D
			if n == null or n == trailer or n.name == "Body":
				continue
			if n.name == "BrakeLights" or ((n.name.begins_with("WheelExtra_") or n is Label3D) and n.position.z < joint):
				root.remove_child(n)
				trailer.add_child(n)
				n.position -= trailer.position
	return root


## Posición z de la rótula de un bus articulado (NAN si no es articulado).
static func joint_z(s: Dictionary) -> float:
	var sections: Array = s.get("sections", [])
	if sections.size() < 2:
		return NAN
	return (float(sections[0][1]) + float(sections[1][0])) * 0.5


## Largo total y extremos en z.
static func z_front(s: Dictionary) -> float:
	return float(s.wheelbase) * 0.5 + float(s.front_overhang)


static func z_rear(s: Dictionary) -> float:
	return -float(s.wheelbase) * 0.5 - float(s.rear_overhang)


## Cajas de colisión [tamaño, centro] en coordenadas del modelo (suelo en y = 0).
static func collision_boxes(spec: Dictionary) -> Array:
	var s := spec_of(spec)
	var zf := z_front(s)
	var zr := z_rear(s)
	var w: float = s.width
	var gc: float = s.clearance
	var out := []
	if s.kind == "bus":
		var joint := joint_z(s)
		var h: float = float(s.roof_y) - gc
		var cy: float = (float(s.roof_y) + gc) * 0.5
		if is_nan(joint):
			out.append([Vector3(w, h, zf - zr), Vector3(0, cy, (zf + zr) * 0.5)])
		else:
			# Articulado: cuerpo delantero fijo y remolque que gira en la rótula
			# (tercer elemento = z de la rótula; lo mueve vehicle_effects.gd).
			out.append([Vector3(w, h, zf - joint), Vector3(0, cy, (zf + joint) * 0.5)])
			out.append([Vector3(w, h, joint - zr - 0.3), Vector3(0, cy, (joint + zr) * 0.5 - 0.15), joint])
		return out
	var belt: float = s.belt_y
	# El chasis empieza 10 cm sobre el borde bajo del modelo: al acelerar o frenar
	# la suspensión cabecea y una caja a ras rozaría el suelo y frenaría el auto.
	var low := gc + 0.1
	out.append([Vector3(w, belt - low, zf - zr - 0.1), Vector3(0, (belt + low) * 0.5, (zf + zr) * 0.5)])
	var cz0: float = s.rw_base_z
	var cz1: float = s.ws_base_z
	out.append([Vector3(w * 0.86, float(s.roof_y) - belt, (cz1 - cz0) * 0.82), Vector3(0, (float(s.roof_y) + belt) * 0.5, (cz0 + cz1) * 0.5)])
	return out


# --- Autos -------------------------------------------------------------------

## Altura del borde superior de la carrocería baja en z (interpola las estaciones).
static func _top_at(st: Array, z: float) -> Array:
	for i in st.size() - 1:
		if z >= st[i][0] and z <= st[i + 1][0]:
			var t: float = (z - float(st[i][0])) / maxf(float(st[i + 1][0]) - float(st[i][0]), 0.0001)
			return [lerpf(st[i][1], st[i + 1][1], t), lerpf(st[i][2], st[i + 1][2], t)]
	return [st[0][1], st[0][2]]


## Estaciones de la carrocería baja, de atrás hacia adelante: [z, alto, ancho relativo].
static func _stations(s: Dictionary) -> Array:
	var zf := z_front(s)
	var zr := z_rear(s)
	var belt: float = s.belt_y
	var deck: float = s.deck_y
	var st := [[zr, float(s.bumper_y), 0.86], [zr + 0.07, deck - 0.1, 0.95], [zr + 0.2, deck - 0.02, 1.0],
			[float(s.rw_base_z) - 0.06, deck, 1.0], [float(s.rw_base_z) + 0.02, belt, 1.0], [float(s.ws_base_z) - 0.04, belt, 1.0],
			[float(s.ws_base_z) + 0.06, float(s.hood_rear_y), 1.0], [zf - 0.3, float(s.hood_front_y), 1.0],
			[zf - 0.1, float(s.hood_front_y) - 0.07, 0.96], [zf, float(s.bumper_y), 0.86]]
	if "bed" in s.features:
		# Camioneta: tras la cabina la carrocería baja hasta el piso del pickup.
		st[3] = [float(s.rw_base_z) - 0.1, belt, 1.0]
		st[2] = [zr + 0.2, belt, 1.0]
		st[1] = [zr + 0.05, belt - 0.02, 0.98]
		st[0] = [zr, belt - 0.04, 0.96]
	if s.modern:
		# Morro y cola redondeados: estaciones intermedias en las curvas extremas.
		var hf: float = s.hood_front_y
		var bp: float = s.bumper_y
		st[st.size() - 2] = [zf - 0.12, hf - 0.03, 0.97]
		st.append([zf - 0.04, lerpf(bp, hf, 0.55), 0.92])
		st.append([zf - 0.2, hf - 0.008, 0.99])
		if not "bed" in s.features:
			st[1] = [zr + 0.05, lerpf(bp, deck - 0.1, 0.7), 0.93]
			st.append([zr + 0.12, deck - 0.05, 0.98])
		st.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return st


static func _zone_color(s: Dictionary, z: float) -> Color:
	var p: Dictionary = s.paint
	for zone in p.zones:
		if z >= zone[0] and z < zone[1]:
			return KC.col(zone[2])
	return KC.col(p.body)


static func _car_body(c: Dictionary) -> void:
	var s: Dictionary = c.spec
	var st := _stations(s)
	var hw: float = float(s.width) * 0.5
	var gc: float = s.clearance
	var yc := gc + 0.2 # bajo el borde más bajo de la carrocería (parachoques)
	var zs := []
	for row in st:
		zs.append(row[0])
	for zone in s.paint.zones:
		for edge in [zone[0], zone[1]]:
			if edge > st[0][0] + 0.02 and edge < st[st.size() - 1][0] - 0.02:
				zs.append(edge)
	zs.sort()
	var rings := []
	for i in zs.size():
		var z: float = zs[i]
		var t := _top_at(st, z)
		var mid: float = (z + float(zs[i + 1])) * 0.5 if i < zs.size() - 1 else z
		var top: float = t[0]
		rings.append(KC.rc(Vector3(0, yc, z), hw * float(t[1]), top - yc, yc - gc - 0.1, _zone_color(s, mid), 1.0,
				{"e": float(s.boxy), "wt": hw * float(t[1]) * (0.84 if s.modern else 0.93)}))
	if s.modern:
		KC.loft(c, "", rings, 24, null, {"axis": "z", "top_light": 0.12, "under_dark": 0.35, "paint": 0.0, "cap_shade": 0.9,
				"grime": float(s.dirt), "grime_height": float(s.belt_y), "smooth": true, "material": paint_gloss()})
	else:
		KC.loft(c, "", rings, 12, null, {"axis": "z", "top_light": 0.3, "under_dark": 0.5, "paint": 0.02, "cap_shade": 0.85,
				"grime": float(s.dirt), "grime_height": float(s.belt_y)})
	# Zócalo y parachoques oscuros (o del color indicado en paint.trim).
	var trim := KC.col(s.paint.trim, DARK)
	var sk := []
	for row in st:
		sk.append(KC.r(Vector3(0, gc + 0.09, row[0] * 1.012), hw * float(row[2]) * 1.012, 0.09, 0.09, 1.0, {"e": 5.0}))
	KC.loft(c, "", sk, 12, trim, {"axis": "z", "paint": 0.0, "grime": float(s.dirt) * 1.3, "grime_height": 0.6})
	if String(s.paint.stripe) != "":
		# Franja a lo largo de los costados (taxi antiguo: banda amarilla).
		var sc := KC.col(s.paint.stripe)
		for sd in [1.0, -1.0]:
			KC.box(c, "", Vector3(hw * sd, float(s.belt_y) - 0.2, (st[1][0] + st[-2][0]) * 0.5), Vector3(0.02, 0.16, st[-2][0] - st[1][0]), sc, {"paint": 0.0})
	# Pasos de rueda: disco oscuro tras cada rueda y aleta sobre ella.
	var r: float = s.wheel_radius
	for sd in [1.0, -1.0]:
		for zz in [float(s.wheelbase) * 0.5, -float(s.wheelbase) * 0.5]:
			var arch := r * (1.1 if s.modern else 1.2)
			KC.disc(c, "", Vector3(hw * sd * 0.985, arch + 0.01, zz), Vector3(sd, 0, 0), arch, 1.0, DARK, 16 if s.modern else 12, 0.03)
			if "flares" in s.features:
				var arc := []
				for k in 7:
					var a := PI * k / 6.0
					arc.append(Vector3(hw * sd, r + 0.01 + sin(a) * r * 1.24, zz + cos(a) * r * 1.24))
				KC.sweep(c, "", arc, 0.035, 4, trim, {"paint": 0.0})


static func _car_cabin(c: Dictionary) -> void:
	var s: Dictionary = c.spec
	var hw: float = float(s.width) * 0.5
	var belt: float = s.belt_y
	var roof: float = s.roof_y
	var rw: float = hw * float(s.roof_width)
	var z0: float = s.rw_base_z
	var z1: float = s.roof_rear_z
	var z2: float = s.roof_front_z
	var z3: float = s.ws_base_z
	var h := roof - belt
	var bw := hw * 0.93
	var g := {"e": 4.0}
	# Vidrios: una burbuja translúcida de luneta a parabrisas.
	var rings := [KC.r(Vector3(0, belt - 0.01, z0), bw, 0.03, 0.02, 1.0, g.merged({"wt": bw})),
			KC.r(Vector3(0, belt - 0.01, z1), bw, h - 0.02, 0.02, 1.0, g.merged({"wt": rw})),
			KC.r(Vector3(0, belt - 0.01, z2), bw, h - 0.02, 0.02, 1.0, g.merged({"wt": rw})),
			KC.r(Vector3(0, belt - 0.01, z3), bw, 0.03, 0.02, 1.0, g.merged({"wt": bw}))]
	var modern: bool = s.modern
	if modern:
		rw *= 0.9
		# Cápsula de vidrio tintado abombada: parabrisas y luneta curvos y pilares
		# oscurecidos (el vidrio envuelve los pilares, como en los autos actuales).
		var wt := {"e": 3.0}
		rings = [KC.r(Vector3(0, belt - 0.01, z0), bw, 0.03, 0.02, 1.0, wt.merged({"wt": bw})),
				KC.r(Vector3(0, belt - 0.01, lerpf(z0, z1, 0.5)), bw * 0.99, h * 0.62, 0.02, 1.0, wt.merged({"wt": lerpf(bw, rw, 0.62)})),
				KC.r(Vector3(0, belt - 0.01, z1), bw * 0.97, h - 0.02, 0.02, 1.0, wt.merged({"wt": rw})),
				KC.r(Vector3(0, belt - 0.01, z2), bw * 0.97, h - 0.02, 0.02, 1.0, wt.merged({"wt": rw})),
				KC.r(Vector3(0, belt - 0.01, lerpf(z3, z2, 0.5)), bw * 0.99, h * 0.64, 0.02, 1.0, wt.merged({"wt": lerpf(bw, rw, 0.64)})),
				KC.r(Vector3(0, belt - 0.01, z3), bw, 0.03, 0.02, 1.0, wt.merged({"wt": bw}))]
	if modern:
		# Opaco negro con barniz: se lee como vidrio tintado y no deja ver un
		# interior vacío (ni suma una superficie transparente).
		KC.loft(c, "", rings, 16, Color("0b0d10"), {"axis": "z", "smooth": true, "paint": 0.0, "top_light": 0.25, "under_dark": 0.0,
				"cap_shade": 1.0, "material": paint_gloss()})
	else:
		KC.add(c, KC.MK.facet(rings, 8, [], KC.FLAT.merged({"axis": "z"})), "", [], Transform3D.IDENTITY, glass())
	# Techo y pilares del color del techo.
	var roof_col := KC.col(s.paint.roof, _zone_color(s, (z1 + z2) * 0.5))
	if modern:
		# Techo "flotante" del color de la carrocería, metido dentro de la cápsula;
		# con techo oscuro no se dibuja: la cápsula es el techo de vidrio.
		if roof_col.get_luminance() > 0.12:
			var gl := {"e": 3.0}
			KC.loft(c, "", [KC.r(Vector3(0, roof - 0.03, z1 + 0.04), rw - 0.04, 0.03, 0.02, 0.95, gl),
					KC.r(Vector3(0, roof - 0.012, (z1 + z2) * 0.5), rw - 0.02, 0.035, 0.03, 1.05, gl),
					KC.r(Vector3(0, roof - 0.03, z2 - 0.04), rw - 0.04, 0.03, 0.02, 0.95, gl)], 16, roof_col,
					{"axis": "z", "top_light": 0.12, "smooth": true, "paint": 0.0, "material": paint_gloss()})
	else:
		KC.loft(c, "", [KC.r(Vector3(0, roof - 0.025, z1 - 0.05), rw + 0.012, 0.04, 0.02, 0.95, {"e": 4.0}),
				KC.r(Vector3(0, roof - 0.015, (z1 + z2) * 0.5), rw + 0.014, 0.045, 0.02, 1.05, {"e": 4.0}),
				KC.r(Vector3(0, roof - 0.025, z2 + 0.05), rw + 0.012, 0.04, 0.02, 0.95, {"e": 4.0})], 8, roof_col, {"axis": "z", "top_light": 0.3})
	var pillar := [[z3, z2 + 0.04, 0.036]]
	if z1 - z0 > 0.12:
		pillar.append([z0, z1 - 0.04, 0.05])
	# Moderno: sin pilares sueltos (la cápsula oscura los envuelve).
	for sd in ([] if modern else [1.0, -1.0]):
		for q in pillar:
			KC.seg(c, "", Vector3(bw * sd, belt, q[0]), Vector3((rw + 0.004) * sd, roof - 0.03, q[1]), [[0.0, q[2]], [1.0, q[2]]], 4, 0.7, roof_col, {"paint": 0.0})
		if z1 - z0 <= 0.12:
			KC.seg(c, "", Vector3(bw * sd, belt, z0 + 0.02), Vector3((rw + 0.004) * sd, roof - 0.03, z1), [[0.0, 0.06], [1.0, 0.06]], 4, 0.6, roof_col, {"paint": 0.0})
		if int(s.doors) >= 4:
			var zb := (z1 + z2) * 0.5 + 0.02
			KC.seg(c, "", Vector3(bw * sd, belt, zb), Vector3((rw + 0.004) * sd, roof - 0.03, zb), [[0.0, 0.04], [1.0, 0.04]], 4, 0.7, roof_col, {"paint": 0.0})
			if "third_window" in s.features:
				KC.seg(c, "", Vector3(bw * sd, belt, z1 - 0.02), Vector3((rw + 0.004) * sd, roof - 0.03, z1 - 0.02), [[0.0, 0.045], [1.0, 0.045]], 4, 0.7, roof_col, {"paint": 0.0})
	# Interior mínimo: asientos, tablero y volante (se ven por los vidrios).
	if modern:
		return
	var seat: Array = s.seat
	var inter := Color("26282d")
	for sd in [1.0, -1.0]:
		KC.box(c, "", Vector3(float(seat[0]) * sd, float(seat[1]) + 0.07, float(seat[2])), Vector3(0.48, 0.14, 0.5), inter, {"paint": 0.0})
		KC.box(c, "", Vector3(float(seat[0]) * sd, float(seat[1]) + 0.42, float(seat[2]) - 0.3), Vector3(0.46, 0.62, 0.12), inter, {"paint": 0.0})
	if int(s.doors) >= 4 and z1 - z0 > 0.12 or "third_window" in s.features:
		KC.box(c, "", Vector3(0, float(seat[1]) + 0.3, float(seat[2]) - 1.0), Vector3(hw * 1.5, 0.6, 0.16), inter, {"paint": 0.0})
	KC.box(c, "", Vector3(0, belt - 0.06, z3 - 0.2), Vector3(hw * 1.6, 0.16, 0.3), inter, {"paint": 0.0})
	var wheel := []
	var wc := Vector3(float(seat[0]), belt - 0.02, z3 - 0.42)
	for k in 9:
		var a := TAU * k / 8.0
		wheel.append(wc + Vector3(cos(a) * 0.17, sin(a) * 0.15, sin(a) * 0.09))
	KC.sweep(c, "", wheel, 0.018, 4, inter.darkened(0.2), KC.FLAT)


static func _car_details(c: Dictionary, root: Node3D) -> void:
	var s: Dictionary = c.spec
	var hw: float = float(s.width) * 0.5
	var zf := z_front(s)
	var zr := z_rear(s)
	var belt: float = s.belt_y
	var feats: Array = s.features
	# Frente: parrilla con barras, emblema, toma inferior y neblineros.
	var by: float = s.bumper_y
	var gh: float = clampf((float(s.hood_front_y) - by) * 0.5, 0.1, 0.24)
	var ev := "ev_grille" in feats
	if ev:
		# Eléctrico: frente liso del color de la carrocería; solo una ranura baja.
		KC.box(c, "", Vector3(0, by - 0.05, zf - 0.01), Vector3(hw * 0.7, 0.04, 0.04), Color("0e0f11"), {"paint": 0.0})
	elif String(s.grille) == "intake":
		# Deportivo: toma ancha oscura sin barras.
		KC.box(c, "", Vector3(0, by + 0.01, zf - 0.03), Vector3(hw * 1.3, gh * 0.9, 0.08), Color("0e0f11"), {"e": 3.5, "segments": 8, "paint": 0.0})
	else:
		KC.box(c, "", Vector3(0, by + 0.03 + gh * 0.5, zf - 0.02), Vector3(hw * 0.9, gh, 0.06), DARK, {"paint": 0.0})
		for k in 3:
			KC.box(c, "", Vector3(0, by + 0.03 + gh * (0.2 + 0.3 * k), zf + 0.012), Vector3(hw * 0.86, 0.014, 0.012), Color("2a2d32") if s.modern else CHROME, {"paint": 0.0})
	KC.disc(c, "", Vector3(0, by + 0.03 + gh * 0.5, zf + 0.022), Vector3(0, 0, 1), 0.045, 1.0, CHROME, 8, 0.012)
	KC.box(c, "", Vector3(0, by - 0.17, zf + 0.0), Vector3(hw * 1.1, 0.07, 0.04), Color("0e0f11"), {"paint": 0.0})
	for sd in [1.0, -1.0]:
		if not ev and String(s.grille) == "bars" and not s.modern:
			KC.disc(c, "", Vector3(hw * 0.72 * sd, by - 0.16, zf - 0.03), Vector3(0, 0, 1), 0.045, 1.0, Color("e8e4d0"), 6, 0.02)
		# Marco oscuro del foco y limpiaparabrisas.
		var hl: Array = s.headlight
		if s.modern:
			# Firma LED: solo un filo oscuro bajo el foco.
			KC.box(c, "", Vector3(hw * float(hl[0]) * sd, float(hl[1]) - float(hl[3]) * 0.5 - 0.012, zf - 0.085), Vector3(float(hl[2]) + 0.02, 0.02, 0.1), DARK, {"e": 3.5, "segments": 8, "paint": 0.0})
		else:
			KC.box(c, "", Vector3(hw * float(hl[0]) * sd, float(hl[1]), zf - 0.085), Vector3(float(hl[2]) + 0.04, float(hl[3]) + 0.04, 0.1), DARK, {"e": 3.5, "segments": 8, "paint": 0.0})
		KC.seg(c, "", Vector3(hw * 0.12 * sd + 0.1, belt + 0.02, float(s.ws_base_z) + 0.01), Vector3(hw * 0.5 * sd + 0.1, belt + 0.07, float(s.ws_base_z) - 0.05),
				[[0.0, 0.008], [1.0, 0.008]], 4, 1.0, Color("0e0f11"), KC.FLAT)
		# Moldura de cintura bajo los vidrios.
		KC.box(c, "", Vector3(hw * 0.955 * sd, belt + 0.004, (float(s.rw_base_z) + float(s.ws_base_z)) * 0.5), Vector3(0.02, 0.022, float(s.ws_base_z) - float(s.rw_base_z) - 0.1), CHROME if int(s.doors) >= 4 else DARK, {"paint": 0.0})
	# Atrás: línea de maleta, escape y parachoques bajo.
	if not "bed" in feats:
		KC.box(c, "", Vector3(0, float(s.deck_y) - 0.2, zr + 0.01), Vector3(hw * 1.5, 0.012, 0.02), DARK, {"paint": 0.0})
	KC.box(c, "", Vector3(0, by - 0.16, zr - 0.0), Vector3(hw * 1.1, 0.07, 0.04), Color("0e0f11"), {"paint": 0.0})
	if not ev and not "diffuser" in feats:
		for ex in s.exhausts:
			KC.seg(c, "", Vector3(hw * float(ex), float(s.clearance) + 0.03, zr + 0.2), Vector3(hw * float(ex), float(s.clearance) + 0.03, zr - 0.04), [[0.0, 0.03], [1.0, 0.03]], 6, 1.0, CHROME, {"paint": 0.0})
	# Labio de los pasos de rueda (todos los autos; los "flares" lo llevan más grueso).
	if not "flares" in feats:
		var wr: float = s.wheel_radius
		for sd in [1.0, -1.0]:
			for zz in [float(s.wheelbase) * 0.5, -float(s.wheelbase) * 0.5]:
				var arc := []
				for k in 7:
					var a := PI * k / 6.0
					arc.append(Vector3(hw * sd, wr + 0.01 + sin(a) * wr * 1.2, zz + cos(a) * wr * 1.2))
				KC.sweep(c, "", arc, 0.014, 4, DARK, {"paint": 0.0})
	# Espejos, manillas y líneas de puerta.
	var zb := (float(s.roof_rear_z) + float(s.roof_front_z)) * 0.5 + 0.02
	for sd in [1.0, -1.0]:
		KC.seg(c, "", Vector3(hw * 0.93 * sd, belt + 0.05, float(s.ws_base_z) - 0.12), Vector3((hw + 0.13) * sd, belt + 0.1, float(s.ws_base_z) - 0.18),
				[[0.0, 0.03], [0.6, 0.07], [1.0, 0.06]], 5, 0.7, KC.col(s.paint.get("mirror", ""), _zone_color(s, float(s.ws_base_z)) if s.modern else DARK), {"paint": 0.0})
		var lines := [float(s.ws_base_z) - 0.05]
		if int(s.doors) >= 4:
			lines.append(zb)
			lines.append(float(s.roof_rear_z) - 0.25 if float(s.roof_rear_z) - float(s.rw_base_z) > 0.12 else float(s.rw_base_z) + 0.1)
		else:
			lines.append(float(s.roof_rear_z) + 0.05)
		for lz in lines:
			KC.box(c, "", Vector3(hw * sd, (belt + float(s.clearance) + 0.2) * 0.5, lz), Vector3(0.012, belt - float(s.clearance) - 0.24, 0.014), DARK, {"paint": 0.0})
		for i in lines.size() - 1:
			if s.modern:
				# Manilla al ras: solo una ranura fina.
				KC.box(c, "", Vector3((hw - 0.002) * sd, belt - 0.12, float(lines[i + 1]) + 0.14), Vector3(0.012, 0.018, 0.14), DARK, {"paint": 0.0})
			else:
				KC.box(c, "", Vector3((hw + 0.006) * sd, belt - 0.1, float(lines[i + 1]) + 0.14), Vector3(0.02, 0.03, 0.12), DARK, {"paint": 0.0})
	# Patentes (el texto lo pone _labels).
	KC.box(c, "", Vector3(0, float(s.bumper_y) - 0.06, zf + 0.012), Vector3(0.4, 0.13, 0.02), Color("f2f2ee"), {"paint": 0.0})
	KC.box(c, "", Vector3(0, float(s.bumper_y) + 0.02, zr - 0.012), Vector3(0.4, 0.13, 0.02), Color("f2f2ee"), {"paint": 0.0})
	if "taxi_sign" in feats:
		var top: float = float(s.roof_y) + 0.05
		var zc := (float(s.roof_rear_z) + float(s.roof_front_z)) * 0.5 + 0.2
		KC.box(c, "", Vector3(0, top + 0.02, zc), Vector3(0.44, 0.04, 0.2), DARK, {"paint": 0.0})
		KC.box(c, "", Vector3(0, top + 0.1, zc), Vector3(0.4, 0.13, 0.15), Color("f2c318"), {"e": 3.5, "segments": 8, "paint": 0.0})
	if "bullbar" in feats:
		for sd in [1.0, -1.0]:
			KC.sweep(c, "", [Vector3(hw * 0.5 * sd, by - 0.22, zf + 0.02), Vector3(hw * 0.5 * sd, by - 0.2, zf + 0.12), Vector3(hw * 0.5 * sd, by + 0.3, zf + 0.12),
					Vector3(hw * 0.5 * sd, by + 0.34, zf + 0.0)], 0.03, 5, DARK, {"paint": 0.0})
		for yy in [by - 0.08, by + 0.3]:
			KC.sweep(c, "", [Vector3(-hw * 0.74, yy - 0.04, zf - 0.02), Vector3(-hw * 0.5, yy, zf + 0.12), Vector3(hw * 0.5, yy, zf + 0.12), Vector3(hw * 0.74, yy - 0.04, zf - 0.02)],
					0.028, 5, DARK, {"paint": 0.0})
	if "bed" in feats:
		# Pickup: piso bajo, barandas y portalón; barra antivuelco opcional.
		var z0: float = float(s.rw_base_z) - 0.12
		var floor_y := belt - 0.42
		KC.box(c, "", Vector3(0, floor_y + 0.02, (z0 + zr) * 0.5), Vector3(hw * 1.7, 0.04, z0 - zr - 0.12), DARK.lightened(0.1), {"paint": 0.0})
		for sd in [1.0, -1.0]:
			KC.box(c, "", Vector3(hw * 0.93 * sd, belt + 0.02, (z0 + zr) * 0.5 + 0.02), Vector3(0.1, 0.1, z0 - zr - 0.1), _zone_color(s, zr + 0.3), {"paint": 0.0})
		KC.box(c, "", Vector3(0, belt + 0.02, zr + 0.06), Vector3(hw * 1.9, 0.1, 0.1), _zone_color(s, zr + 0.1), {"paint": 0.0})
		if "rollbar" in feats:
			for sd in [1.0, -1.0]:
				KC.sweep(c, "", [Vector3(hw * 0.86 * sd, belt + 0.06, z0 - 0.75), Vector3(hw * 0.8 * sd, float(s.roof_y) - 0.02, z0 - 0.22),
						Vector3(hw * 0.8 * sd, float(s.roof_y) - 0.02, z0 - 0.08), Vector3(hw * 0.86 * sd, belt + 0.06, z0 - 0.04)], 0.035, 5, DARK, {"paint": 0.0})
			KC.sweep(c, "", [Vector3(-hw * 0.8, float(s.roof_y) - 0.02, z0 - 0.15), Vector3(hw * 0.8, float(s.roof_y) - 0.02, z0 - 0.15)], 0.035, 5, DARK, {"paint": 0.0})
	if "spoiler" in feats:
		KC.box(c, "", Vector3(0, float(s.deck_y) + 0.1, zr + 0.16), Vector3(hw * 1.7, 0.03, 0.16), _zone_color(s, zr + 0.1), {"paint": 0.0})
		for sd in [1.0, -1.0]:
			KC.box(c, "", Vector3(hw * 0.7 * sd, float(s.deck_y) + 0.05, zr + 0.18), Vector3(0.04, 0.1, 0.1), DARK, {"paint": 0.0})
	if "steps" in feats:
		for sd in [1.0, -1.0]:
			KC.box(c, "", Vector3((hw + 0.06) * sd, float(s.clearance) + 0.08, 0.0), Vector3(0.14, 0.05, float(s.wheelbase) * 0.6), DARK, {"paint": 0.0})
	if "hood_scoop" in feats:
		KC.box(c, "", Vector3(0, float(s.hood_rear_y) + 0.0, float(s.ws_base_z) + 0.55), Vector3(hw * 0.7, 0.05, 0.9), _zone_color(s, zf - 0.5).darkened(0.12), {"e": 3.5, "segments": 8, "paint": 0.0})
	# Aerodinámica de deportivos (opcional): splitter, difusor, tomas laterales, alerón GT.
	var gc: float = s.clearance
	if "splitter" in feats:
		KC.box(c, "", Vector3(0, gc + 0.03, zf - 0.1), Vector3(hw * 1.86, 0.025, 0.3), Color("0e0f11"), {"paint": 0.0})
	if "diffuser" in feats:
		var dy := gc + 0.1
		KC.box(c, "", Vector3(0, dy, zr + 0.12), Vector3(hw * 1.5, 0.16, 0.3), Color("0e0f11"), {"paint": 0.0})
		for k in 5:
			KC.box(c, "", Vector3(hw * (-0.6 + 0.3 * k), dy - 0.01, zr + 0.0), Vector3(0.02, 0.14, 0.12), DARK, {"paint": 0.0})
		for ex in s.exhausts:
			KC.seg(c, "", Vector3(hw * float(ex), dy + 0.16, zr + 0.2), Vector3(hw * float(ex), dy + 0.16, zr - 0.05), [[0.0, 0.045], [1.0, 0.045]], 8, 1.0, CHROME.darkened(0.3), {"paint": 0.0})
			KC.disc(c, "", Vector3(hw * float(ex), dy + 0.16, zr - 0.05), Vector3(0, 0, -1), 0.034, 1.0, Color("0e0f11"), 8, 0.01)
	if "side_intakes" in feats:
		# Tras las puertas, delante de la rueda trasera; "paint.blade" pinta un panel
		# de contraste alrededor (sideblade).
		var wr: float = s.wheel_radius
		var ia := -float(s.wheelbase) * 0.5 + wr * 1.25 + 0.04
		var ib := minf(ia + 0.62, float(s.roof_rear_z) + 0.3)
		var y0 := gc + 0.28
		var y1 := belt - 0.06
		for sd in [1.0, -1.0]:
			var iy0 := y0
			if String(s.paint.get("blade", "")) != "":
				# Con sideblade la toma es solo una ranura en el borde superior del panel.
				KC.box(c, "", Vector3(hw * sd, (y0 + y1) * 0.5 - 0.04, (ia + ib) * 0.5 + 0.08), Vector3(0.03, y1 - y0 + 0.12, ib - ia + 0.2), KC.col(s.paint.blade), {"paint": 0.0})
				iy0 = y1 - 0.12
			KC.box(c, "", Vector3((hw + 0.006) * sd, (iy0 + y1) * 0.5, (ia + ib) * 0.5), Vector3(0.03, y1 - iy0, ib - ia), Color("0e0f11"), {"paint": 0.0})
			KC.seg(c, "", Vector3((hw + 0.014) * sd, y0, ib + 0.02), Vector3((hw + 0.014) * sd, y1, ib - 0.16), [[0.0, 0.02], [1.0, 0.02]], 4, 0.6, _zone_color(s, ib), {"paint": 0.0})
	if "gt_wing" in feats:
		var wy: float = float(s.deck_y) + 0.3
		var wz := zr + 0.22
		var wc := KC.col(s.paint.get("wing", ""), DARK)
		KC.box(c, "", Vector3(0, wy, wz), Vector3(hw * 1.8, 0.03, 0.26), wc, {"paint": 0.0})
		for sd in [1.0, -1.0]:
			KC.box(c, "", Vector3(hw * 0.9 * sd, wy - 0.03, wz), Vector3(0.02, 0.14, 0.3), wc, {"paint": 0.0})
			KC.seg(c, "", Vector3(hw * 0.35 * sd, float(s.deck_y) - 0.06, wz + 0.08), Vector3(hw * 0.35 * sd, wy, wz), [[0.0, 0.025], [1.0, 0.02]], 4, 0.5, DARK, {"paint": 0.0})
	if s.has("shield"):
		# Escudo institucional simplificado en ambas puertas.
		for sd in [1.0, -1.0]:
			var sp := Vector3((hw + 0.004) * sd, float(s.shield[1]), float(s.shield[0]))
			KC.disc(c, "", sp, Vector3(sd, 0, 0), 0.15, 1.15, KC.col(s.paint.body), 6, 0.012)
			KC.disc(c, "", sp + Vector3(0.006 * sd, 0, 0), Vector3(sd, 0, 0), 0.105, 1.15, Color("ecece8"), 6, 0.012)
			KC.disc(c, "", sp + Vector3(0.012 * sd, 0, 0), Vector3(sd, 0, 0), 0.06, 1.0, KC.col(s.paint.body), 5, 0.012)
	_lights(c, root, zf, zr)
	if "lightbar" in feats:
		_lightbar(root, Vector3(0, float(s.roof_y) + 0.03, (float(s.roof_rear_z) + float(s.roof_front_z)) * 0.5 + 0.25), hw * float(s.roof_width) * 1.5)


## Focos y luces de freno: nodos con material emisivo compartido (contrato).
static func _lights(c: Dictionary, root: Node3D, zf: float, zr: float) -> void:
	var s: Dictionary = c.spec
	var head := StandardMaterial3D.new()
	head.albedo_color = Color("fff6dc")
	head.emission_enabled = true
	head.emission = Color("fff2c8")
	head.emission_energy_multiplier = 1.2
	var brake := StandardMaterial3D.new()
	brake.albedo_color = Color("a3161a")
	brake.emission_enabled = true
	brake.emission = Color("ff1e1e")
	brake.emission_energy_multiplier = 0.2
	var hl: Array = s.headlight
	var tl: Array = s.taillight
	var hw: float = float(s.width) * 0.5
	for spec in [["Headlights", head, hl, zf - 0.07, 1.0], ["BrakeLights", brake, tl, zr + 0.05, -1.0]]:
		var node := Node3D.new()
		node.name = spec[0]
		root.add_child(node)
		var d: Array = spec[2]
		# Las dos luces del grupo van en una sola malla (un draw call por grupo).
		var lc := KC.ctx({})
		for sd in [1.0, -1.0]:
			KC.box(lc, "", Vector3(hw * float(d[0]) * sd, float(d[1]), float(spec[3])), Vector3(float(d[2]), float(d[3]), 0.1), Color.WHITE, {"e": 3.5, "segments": 8})
		if spec[0] == "Headlights" and "front_lightbar" in s.get("features", []):
			KC.box(lc, "", Vector3(0, float(d[1]) + float(d[3]) * 0.5, float(spec[3]) + 0.01), Vector3(hw * 2.0 * float(d[0]), 0.018, 0.08), Color.WHITE, {"e": 3.5, "segments": 8})
		if spec[0] == "BrakeLights" and "rear_lightbar" in s.get("features", []):
			# Barra trasera continua entre ambas luces (misma malla y material).
			KC.box(lc, "", Vector3(0, float(d[1]), float(spec[3])), Vector3(hw * 2.0 * float(d[0]), float(d[3]) * 0.45, 0.09), Color.WHITE, {"e": 3.5, "segments": 8})
		var mi := KC.static_mesh(lc.parts, "Light")
		mi.material_override = spec[1]
		node.add_child(mi)


## Baliza: base gris y dos módulos azules emisivos (nodo "Lightbar").
static func _lightbar(root: Node3D, pos: Vector3, width: float) -> void:
	var node := Node3D.new()
	node.name = "Lightbar"
	node.position = pos
	root.add_child(node)
	var bc := KC.ctx({})
	KC.box(bc, "", Vector3(0, 0.03, 0), Vector3(width, 0.05, 0.3), Color("2a2c30"), {"paint": 0.0})
	KC.box(bc, "", Vector3(0, 0.09, 0), Vector3(width * 0.2, 0.09, 0.26), Color("b9bcc3"), {"paint": 0.0})
	for sd in [1.0, -1.0]:
		KC.box(bc, "", Vector3(width * 0.36 * sd, 0.0, 0.0), Vector3(0.04, 0.1, 0.06), Color("2a2c30"), {"paint": 0.0})
	node.add_child(KC.static_mesh(bc.parts, "Base"))
	for sd in [1.0, -1.0]:
		var lc := KC.ctx({})
		KC.box(lc, "", Vector3(width * 0.3 * sd, 0.095, 0), Vector3(width * 0.38, 0.1, 0.27), Color.WHITE, {"e": 3.5, "segments": 8})
		var mi := KC.static_mesh(lc.parts, "Blue_L" if sd > 0 else "Blue_R")
		mi.material_override = KC.emissive(Color("1f6bff"), 1.6).duplicate()
		node.add_child(mi)


# --- Ruedas --------------------------------------------------------------------

static var _wheel_cache := {}


static func wheel_mesh(radius: float, width: float, rim: String, rim_color: Color, low_profile := false) -> ArrayMesh:
	var key := "%s|%s|%s|%s|%s" % [radius, width, rim, rim_color.to_html(), low_profile]
	if _wheel_cache.has(key):
		return _wheel_cache[key]
	var c := KC.ctx({})
	var hw := width * 0.5
	var tire := Color("1b1b1d")
	# Neumático con hombros achaflanados (eje de giro = X tras rotar la pieza).
	var rot := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var rings := [KC.r(Vector3(0, 0, -hw), radius * 0.82, radius * 0.82, radius * 0.82, 0.8), KC.r(Vector3(0, 0, -hw + 0.035), radius, radius, radius, 1.0),
			KC.r(Vector3(0, 0, hw - 0.035), radius, radius, radius, 1.0), KC.r(Vector3(0, 0, hw), radius * 0.82, radius * 0.82, radius * 0.82, 0.8)]
	KC.add(c, KC.MK.facet(rings, 20 if low_profile else 16, KC.tones(tire), KC.PAINT.merged({"axis": "z", "top_light": 0.0, "under_dark": 0.0, "cap_shade": 0.6})), "", [], rot)
	var rr := radius * (0.76 if low_profile else 0.64)
	for sd in [1.0, -1.0]:
		var face := Vector3(hw * sd, 0, 0)
		var n := Vector3(sd, 0, 0)
		match rim:
			"steel":
				KC.disc(c, "", face + n * 0.004, n, rr, 1.0, rim_color, 10, 0.02)
				KC.disc(c, "", face + n * 0.012, n, rr * 0.42, 1.0, rim_color.lightened(0.15), 8, 0.02)
				for k in 5:
					var a := TAU * k / 5.0
					KC.disc(c, "", face + n * 0.012 + Vector3(0, cos(a), sin(a)) * rr * 0.7, n, rr * 0.11, 1.0, Color("0e0e10"), 5, 0.01)
			"alloy":
				KC.disc(c, "", face - n * 0.02, n, rr * 1.05, 1.0, Color("111113"), 16 if low_profile else 10, 0.01)
				if low_profile:
					# Llanta moderna: aro visible y 10 rayos finos en pares.
					KC.disc(c, "", face + n * 0.002, n, rr * 1.04, 1.0, rim_color.darkened(0.15), 20, 0.006)
					KC.disc(c, "", face + n * 0.006, n, rr * 0.9, 1.0, Color("111113"), 20, 0.006)
					for k in 10:
						var a := TAU * floorf(k / 2.0) / 5.0 + (0.11 if k % 2 == 1 else -0.11)
						var dir := Vector3(0, cos(a), sin(a))
						KC.seg(c, "", face + n * 0.012 + dir * rr * 0.2, face + n * 0.008 + dir * rr * 0.92, [[0.0, 0.028], [1.0, 0.018]], 4, 0.4, rim_color, {"paint": 0.0})
				else:
					for k in 5:
						var a := TAU * k / 5.0
						var dir := Vector3(0, cos(a), sin(a))
						KC.seg(c, "", face + n * 0.008, face + n * 0.004 + dir * rr * 1.04, [[0.0, 0.05], [1.0, 0.032]], 4, 0.45, rim_color, {"paint": 0.0})
				KC.disc(c, "", face + n * 0.016, n, rr * 0.24, 1.0, rim_color.lightened(0.1), 12 if low_profile else 8, 0.02)
			"bus":
				KC.disc(c, "", face - n * 0.03, n, rr * 1.05, 1.0, rim_color.darkened(0.25), 12, 0.01)
				KC.disc(c, "", face + n * 0.01, n, rr * 0.5, 1.0, rim_color, 10, 0.05)
				for k in 8:
					var a := TAU * k / 8.0
					KC.disc(c, "", face + n * 0.04 + Vector3(0, cos(a), sin(a)) * rr * 0.36, n, rr * 0.06, 1.0, rim_color.darkened(0.4), 4, 0.01)
			_:
				KC.disc(c, "", face + n * 0.004, n, rr * 1.04, 1.0, rim_color, 12, 0.02)
				KC.disc(c, "", face + n * 0.014, n, rr * 0.3, 1.0, rim_color.darkened(0.2), 8, 0.02)
				for k in 6:
					var a := TAU * k / 6.0
					var dir := Vector3(0, cos(a), sin(a))
					KC.seg(c, "", face + n * 0.014 + dir * rr * 0.36, face + n * 0.014 + dir * rr * 0.92, [[0.0, 0.012], [1.0, 0.02]], 4, 0.3, rim_color.darkened(0.25), KC.FLAT)
	var mesh: ArrayMesh = KC.static_mesh(c.parts).mesh
	_wheel_cache[key] = mesh
	return mesh


static func _wheels(root: Node3D, s: Dictionary) -> void:
	var r: float = s.wheel_radius
	var mesh := wheel_mesh(r, float(s.tire_width), String(s.rim), KC.col(s.rim_color), s.modern)
	var axles := [["F", float(s.wheelbase) * 0.5], ["R", -float(s.wheelbase) * 0.5]]
	for spec in axles:
		for side in [["L", 1.0], ["R", -1.0]]:
			_wheel_node(root, "Wheel_" + String(spec[0]) + String(side[0]), Vector3(float(s.track) * 0.5 * float(side[1]), r, spec[1]), mesh)
	var k := 0
	for z in s.get("extra_axles", []):
		for side in [["L", 1.0], ["R", -1.0]]:
			_wheel_node(root, "WheelExtra_%d%s" % [k, side[0]], Vector3(float(s.track) * 0.5 * float(side[1]), r, z), mesh)
		k += 1


static func _wheel_node(root: Node3D, node_name: String, pos: Vector3, mesh: ArrayMesh) -> void:
	var w := Node3D.new()
	w.name = node_name
	w.position = pos
	root.add_child(w)
	var spin := Node3D.new()
	spin.name = "Spin"
	w.add_child(spin)
	var mi := MeshInstance3D.new()
	mi.name = "Tire"
	mi.mesh = mesh
	spin.add_child(mi)


# --- Señalética (Label3D) ------------------------------------------------------------

## Texto pegado a una superficie. face: front|back|left|right|top.
static func label(root: Node3D, text: String, pos: Vector3, face: String, height: float, color: Color, node_name := "") -> Label3D:
	var l := Label3D.new()
	l.name = node_name if node_name != "" else "Label_" + text.validate_node_name().substr(0, 12)
	l.text = text
	l.font_size = 96
	l.pixel_size = height / 96.0 * 1.35
	l.modulate = color
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	# De lejos el texto no se lee: se deja de dibujar (cada rótulo es un draw call).
	l.visibility_range_end = maxf(45.0, height * 320.0)
	l.position = pos
	var rots := {"front": Vector3.ZERO, "back": Vector3(0, 180, 0), "left": Vector3(0, 90, 0), "right": Vector3(0, -90, 0), "top": Vector3(-90, 0, 0)}
	l.rotation_degrees = rots.get(face, Vector3.ZERO)
	root.add_child(l)
	return l


static func _labels(root: Node3D, s: Dictionary) -> void:
	var zf := z_front(s)
	var zr := z_rear(s)
	var hw: float = float(s.width) * 0.5
	if String(s.plate) != "":
		var py: float = float(s.get("plate_y", float(s.bumper_y) - 0.06))
		label(root, s.plate, Vector3(0, py, zf + (0.026 if s.kind != "bus" else 0.03)), "front", 0.085, Color("16161a"), "PlateFront")
		label(root, s.plate, Vector3(0, float(s.get("plate_rear_y", py + 0.08)), zr - 0.026), "back", 0.085, Color("16161a"), "PlateRear")
	if "taxi_sign" in s.features:
		var zc := (float(s.roof_rear_z) + float(s.roof_front_z)) * 0.5 + 0.2
		label(root, "TAXI", Vector3(0, float(s.roof_y) + 0.15, zc + 0.079), "front", 0.085, Color("16161a"), "TaxiFront")
		label(root, "TAXI", Vector3(0, float(s.roof_y) + 0.15, zc - 0.079), "back", 0.085, Color("16161a"), "TaxiRear")
	# labels: [texto, cara, [x, y, z], alto, color]; en "left"/"right" x se ignora (va al costado).
	for q in s.labels:
		var p := Vector3(q[2][0], q[2][1], q[2][2])
		var face: String = q[1]
		if face == "left":
			p.x = hw + 0.012
		elif face == "right":
			p.x = -hw - 0.012
		label(root, q[0], p, face, q[3], KC.col(q[4]))


# --- Buses -----------------------------------------------------------------------

static func _bus(c: Dictionary, root: Node3D) -> void:
	var s: Dictionary = c.spec
	var hw: float = float(s.width) * 0.5
	var zf := z_front(s)
	var zr := z_rear(s)
	var gc: float = s.clearance
	var roof: float = s.roof_y
	var body := KC.col(s.paint.body)
	var white := KC.col(s.paint.roof, Color("ecece8"))
	var belt: float = s.belt_y # borde inferior de las ventanas
	var win_top := roof - 0.42
	var yc := (roof + gc) * 0.5
	var sections: Array = s.get("sections", [[zr, zf]])
	var e := {"e": 7.0}
	for sec in sections:
		var a: float = sec[0]
		var b: float = sec[1]
		var front_most := is_equal_approx(b, zf)
		var rings := [KC.r(Vector3(0, yc, a), hw * 0.97, roof - yc - 0.06, yc - gc, 0.95, e), KC.r(Vector3(0, yc, a + 0.12), hw, roof - yc, yc - gc, 1.0, e),
				KC.r(Vector3(0, yc, b - (0.45 if front_most else 0.12)), hw, roof - yc, yc - gc, 1.0, e)]
		if front_most:
			rings.append(KC.r(Vector3(0, yc, b - 0.12), hw * 0.985, roof - yc - 0.03, yc - gc, 1.0, e))
			rings.append(KC.r(Vector3(0, yc - 0.02, b), hw * 0.93, roof - yc - 0.16, yc - gc - 0.04, 0.95, e))
		else:
			rings.append(KC.r(Vector3(0, yc, b), hw * 0.97, roof - yc - 0.06, yc - gc, 0.95, e))
		if s.modern:
			KC.loft(c, "", rings, 20, body, {"axis": "z", "top_light": 0.12, "under_dark": 0.3, "paint": 0.0, "cap_shade": 0.95,
					"grime": float(s.dirt), "grime_height": 1.5, "smooth": true, "material": paint_gloss()})
		else:
			KC.loft(c, "", rings, 12, body, {"axis": "z", "top_light": 0.25, "under_dark": 0.4, "paint": 0.02, "cap_shade": 0.9,
					"grime": float(s.dirt), "grime_height": 1.5})
		# Techo blanco y banda de ventanas (vidrio oscuro) con pilares.
		KC.box(c, "", Vector3(0, roof + 0.02, (a + b) * 0.5 - (0.2 if front_most else 0.0)), Vector3(hw * 1.86, 0.09, b - a - (0.9 if front_most else 0.3)), white, {"e": 5.0, "segments": 8})
		for sd in [1.0, -1.0]:
			# Vidrio opaco oscuro: detrás hay carrocería maciza, así que no se transparenta.
			KC.loft(c, "", [KC.r(Vector3(hw * sd, belt, (a + b) * 0.5), 0.012, (b - a) * 0.5 - (0.5 if front_most else 0.16), (b - a) * 0.5 - 0.16, 0.8, {"e": 8.0}),
					KC.r(Vector3(hw * sd, win_top, (a + b) * 0.5), 0.012, (b - a) * 0.5 - (0.5 if front_most else 0.16), (b - a) * 0.5 - 0.16, 1.5, {"e": 8.0})], 4,
					Color("0b0d10") if s.modern else BUS_GLASS, {"paint": 0.0, "top_light": 0.2 if s.modern else 0.0, "under_dark": 0.0, "material": paint_gloss() if s.modern else null})
			var z := a + 0.16
			while z < b - 0.3:
				KC.box(c, "", Vector3((hw + 0.008) * sd, (belt + win_top) * 0.5, z), Vector3(0.03, win_top - belt + 0.04, 0.07), DARK, {"paint": 0.0})
				z += float(s.get("window_pitch", 1.45))
	# Fuelle del articulado.
	for i in sections.size() - 1:
		var a: float = sections[i][1]
		var b: float = sections[i + 1][0]
		var fr := []
		# Se mete medio metro dentro de cada cuerpo: al doblar no deja hueco.
		# Dos mitades: la trasera gira con el remolque (queda en el nodo Trailer).
		var mid := (a + b) * 0.5
		for half in [[a - 0.55, mid + 0.04], [mid - 0.04, b + 0.55]]:
			fr = []
			var n := 7
			for k in n + 1:
				var z := lerpf(half[0], half[1], float(k) / n)
				var pinch := 0.94 if k % 2 == 1 else 0.985
				fr.append(KC.r(Vector3(0, yc, z), hw * pinch, (roof - yc) * pinch, (yc - gc) * 0.98, 0.8 if k % 2 == 1 else 1.0, e))
			KC.loft(c, "", fr, 12, Color("2a2c30"), {"axis": "z", "paint": 0.0})
	# Frente: parabrisas, letrero de recorrido, máscara oscura.
	var ws_top := roof - 0.5
	KC.loft(c, "", [KC.r(Vector3(0, belt - 0.3, zf + 0.012), hw * 0.88, 0.012, 0.012, 0.8, {"e": 8.0}), KC.r(Vector3(0, ws_top, zf + 0.012), hw * 0.86, 0.012, 0.012, 1.6, {"e": 8.0})],
			4, Color("0b0d10") if s.modern else BUS_GLASS, {"paint": 0.0, "top_light": 0.0, "under_dark": 0.0, "material": paint_gloss() if s.modern else null})
	KC.box(c, "", Vector3(0, roof - 0.32, zf + 0.0), Vector3(hw * 1.72, 0.3, 0.06), Color("101114"), {"paint": 0.0})
	KC.box(c, "", Vector3(0, belt - 0.42, zf + 0.004), Vector3(hw * 1.5, 0.05, 0.04), CHROME, {"paint": 0.0})
	KC.box(c, "", Vector3(0, gc + 0.16, zf + 0.0), Vector3(hw * 1.9, 0.3, 0.1), DARK, {"e": 5.0, "segments": 8, "paint": 0.0})
	KC.box(c, "", Vector3(0, gc + 0.16, zr - 0.0), Vector3(hw * 1.9, 0.3, 0.1), DARK, {"e": 5.0, "segments": 8, "paint": 0.0})
	# Espejos "oreja".
	for sd in [1.0, -1.0]:
		KC.sweep(c, "", [Vector3(hw * 0.96 * sd, roof - 0.5, zf - 0.2), Vector3((hw + 0.22) * sd, roof - 0.55, zf + 0.12), Vector3((hw + 0.24) * sd, roof - 0.95, zf + 0.14)], 0.025, 4, DARK, {"paint": 0.0})
		KC.box(c, "", Vector3((hw + 0.24) * sd, roof - 1.1, zf + 0.14), Vector3(0.06, 0.34, 0.16), DARK, {"paint": 0.0})
	# Puertas del lado derecho (acera, -X): vidrio alto con marco y barras amarillas.
	for dz in s.get("door_z", []):
		var dw: float = s.get("door_width", 1.25)
		KC.box(c, "", Vector3(-hw - 0.006, (gc + 0.3 + win_top) * 0.5, dz), Vector3(0.03, win_top - gc - 0.26, dw), Color("16181c"), {"paint": 0.0})
		KC.loft(c, "", [KC.r(Vector3(-hw - 0.024, gc + 0.42, dz), 0.008, dw * 0.5 - 0.07, dw * 0.5 - 0.07, 0.9, {"e": 8.0}),
				KC.r(Vector3(-hw - 0.024, win_top - 0.08, dz), 0.008, dw * 0.5 - 0.07, dw * 0.5 - 0.07, 1.7, {"e": 8.0})], 4, BUS_GLASS, {"paint": 0.0, "top_light": 0.0, "under_dark": 0.0})
		KC.box(c, "", Vector3(-hw - 0.03, (gc + 0.3 + win_top) * 0.5, dz), Vector3(0.02, win_top - gc - 0.3, 0.04), Color("16181c"), {"paint": 0.0})
		for sgn in [1.0, -1.0]:
			KC.seg(c, "", Vector3(-hw - 0.036, gc + 0.7, dz + dw * 0.1 * sgn), Vector3(-hw - 0.036, gc + 1.5, dz + dw * 0.38 * sgn), [[0.0, 0.016], [1.0, 0.016]], 4, 1.0, Color("e0b030"), KC.FLAT)
	# Pasos de rueda.
	var r: float = s.wheel_radius
	var wz := [float(s.wheelbase) * 0.5, -float(s.wheelbase) * 0.5]
	wz.append_array(s.get("extra_axles", []))
	for sd in [1.0, -1.0]:
		for zz in wz:
			KC.disc(c, "", Vector3((hw + 0.004) * sd, r * 1.2 + 0.01, zz), Vector3(sd, 0, 0), r * 1.2, 1.0, DARK, 12, 0.012)
	# Equipos del techo (aire acondicionado; baterías en el eléctrico).
	for pod in s.get("roof_pods", []):
		KC.box(c, "", Vector3(0, roof + 0.06 + float(pod[2]) * 0.5, pod[0]), Vector3(hw * 1.5, pod[2], pod[1]), white, {"e": 4.0, "segments": 8})
	# Rejilla trasera del motor y asiento del conductor.
	for k in 4:
		KC.box(c, "", Vector3(0, gc + 0.55 + k * 0.07, zr - 0.012), Vector3(hw * 1.1, 0.025, 0.02), DARK, {"paint": 0.0})
	var seat: Array = s.seat
	KC.box(c, "", Vector3(seat[0], float(seat[1]) + 0.07, seat[2]), Vector3(0.5, 0.14, 0.5), Color("26282d"), {"paint": 0.0})
	KC.box(c, "", Vector3(seat[0], float(seat[1]) + 0.5, float(seat[2]) - 0.3), Vector3(0.48, 0.8, 0.12), Color("26282d"), {"paint": 0.0})
	_lights(c, root, zf + 0.03, zr - 0.02)
