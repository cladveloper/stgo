extends RefCounted
## Kit de personajes: construye un personaje completo a partir de una FICHA
## (Dictionary). Todos los personajes del juego (humanos, ranas, ratas) salen de
## aquí, así comparten escala, articulaciones, materiales y calidad geométrica.
## Guía: docs/CHARACTER_PIPELINE.md. Biblia visual: docs/ART_DIRECTION.md.
##
## - Esqueleto: rig-humanoid-01 sin cambios (las animaciones compartidas calzan).
## - Proporción "3,5 cabezas": cabeza grande y legible, manos y pies grandes.
##   Medidas en unidades del rig (≈ 2,1 de alto); `scale` da la estatura final.
## - Extremidades y torso son lofts continuos con pesos mezclados por anillo
##   (doblan en codo, rodilla y cintura sin huecos).
## - Vestuario = color por anillo + piezas agregadas (pretina, capucha, solapas…).
##
## Ficha (todas las claves son opcionales; ver DEFAULTS y TOPS):
##   name, species (human|frog|rat), scale, skin, skin2,
##   build {girth, belly, shoulders, legs, arms, hips},
##   head {…según especie, ver character_heads.gd},
##   top {type, color, trim, inner, sleeve, hood, pocket, cords, tucked, hem, open,
##        lapels, zipper, tie, collar, band, tails, midriff, pattern, closed, buttons, flaps,
##        hoops (franjas reflectantes), pouches (bolsillos tácticos), arm_sleeve (manga bajo un chaleco)},
##   gloves (color de guantes; vacío = manos desnudas),
##   bottom {type (pants|shorts|skirt|mini), color, fit, rips, cuffs, tights, belt},
##   shoes {type (sneaker|dress|boot|combat|riding|heel|flat), color, sole, accent},
##   props [..], weapon, extras [..]  (ver character_props.gd)

const Rig := preload("res://asset-library/characters/rig-humanoid-01/source/generator.gd")
const KC := preload("res://scripts/kit/kit_common.gd")
const Heads := preload("res://scripts/kit/character_heads.gd")
const Props := preload("res://scripts/kit/character_props.gd")
const Dyn := preload("res://scripts/character/bone_dynamics.gd")
const Carry := preload("res://scripts/character/prop_carry.gd")
const Blink := preload("res://scripts/character/face_blink.gd")

const DEFAULTS := {
	"name": "Personaje",
	"species": "human",
	"scale": 0.82,
	"skin": "#e3b596",
	"skin2": "",
	"build": {"girth": 1.0, "belly": 0.0, "shoulders": 1.0, "legs": 1.0, "arms": 1.0, "hips": 1.0},
	"head": {},
	"top": {"type": "tee", "color": "#8a8f98"},
	"bottom": {"type": "pants", "color": "#2a2c33", "fit": "regular", "rips": false, "cuffs": false, "tights": "", "belt": ""},
	"shoes": {"type": "sneaker", "color": "#2b2b30", "sole": "#d9d6cf", "accent": ""},
	"props": [],
	"weapon": "",
	"extras": [],
}

## Valores por tipo de prenda superior (la ficha los puede pisar).
const TOPS := {
	"tee": {"sleeve": "short", "hem": 0.88},
	"shirt": {"sleeve": "long", "collar": true, "tucked": true, "cuff": true},
	"hoodie": {"sleeve": "long", "hood": "down", "pocket": true, "cords": true, "band": true, "hem": 0.82, "cuff": true, "loose": 0.018},
	"sweater": {"sleeve": "long", "band": true, "hem": 0.82, "cuff": true, "loose": 0.016, "roll": true},
	"jacket": {"sleeve": "long", "open": true, "lapels": true, "hem": 0.88, "loose": 0.012},
	"suit": {"sleeve": "long", "open": true, "lapels": true, "hem": 0.8, "collar": true, "loose": 0.008, "shirt_cuff": true},
	"cardigan": {"sleeve": "long", "open": true, "hem": 0.78, "band": true, "cuff": true, "loose": 0.014},
	"coat": {"sleeve": "long", "open": true, "lapels": true, "hem": 0.86, "tails": 0.42, "loose": 0.012},
	"vest": {"sleeve": "none", "open": true, "hem": 0.92, "loose": 0.01},
	"crop": {"sleeve": "rolled", "open": true, "hem": 1.2, "midriff": true, "loose": 0.01},
	# Chaqueta deportiva cerrada: cierre al centro, cuello alto, franjas en las mangas.
	"track": {"sleeve": "long", "zipper": true, "stand": true, "cuff": true, "band": true, "hem": 0.92, "loose": 0.014, "stripes": 2},
	# Top strapless (sigue en falda si la ficha pone `bottom.type: mini` del mismo color).
	"tube": {"sleeve": "none", "hem": 0.92, "strapless": 1.36, "loose": 0.004},
	# Guerrera de uniforme: cerrada, cuello alto, botonadura al centro y bolsillos de pecho con tapa.
	"tunic": {"sleeve": "long", "stand": true, "cuff": true, "hem": 0.8, "loose": 0.012, "buttons": "#c9a640", "flaps": true},
}
const TOP_BASE := {"type": "tee", "color": "#8a8f98", "trim": "", "inner": "#e9e6de", "sleeve": "short", "hood": "none",
	"pocket": false, "cords": false, "tucked": false, "hem": 0.86, "open": false, "lapels": false, "zipper": false, "tie": "",
	"collar": false, "band": false, "cuff": false, "shirt_cuff": false, "tails": 0.0, "midriff": false, "loose": 0.006,
	"roll": false, "pattern": "", "pattern_color": "", "arm_color": "", "closed": false, "stand": false, "stripes": 0,
	"stripe_color": "#ecebe4", "strapless": 0.0, "buttons": "", "flaps": false, "hoops": "", "pouches": "", "arm_sleeve": "long"}
const FIT := {"slim": 0.88, "regular": 1.0, "wide": 1.14}


static func build(spec := {}) -> Node3D:
	var s := KC.merge(DEFAULTS, spec)
	s["top"] = TOP_BASE.merged(TOPS.get(s.top.get("type", "tee"), {}), true).merged(s.top, true)
	var root := Node3D.new()
	root.name = String(s.name).to_pascal_case()
	# La escala va en un nodo intermedio: glTF descarta la escala del nodo raíz
	# y la del esqueleto, pero respeta la de los padres de las articulaciones.
	var holder := Node3D.new()
	holder.name = "Scale"
	holder.scale = Vector3.ONE * float(s.scale)
	root.add_child(holder)
	var skel := Rig.build_skeleton()
	holder.add_child(skel)
	var c := KC.ctx(s)
	# Huesos dinámicos (pelo): los piden las piezas con KC.dyn(); chocan con el cuerpo.
	c["dyn"] = []
	c["colliders"] = [{"bone": "Chest", "center": Vector3(0, 1.33, 0.0), "radius": 0.2}, {"bone": "Spine", "center": Vector3(0, 1.12, 0.0), "radius": 0.18},
			{"bone": "Chest", "center": Vector3(0.21, 1.41, 0.0), "radius": 0.1}, {"bone": "Chest", "center": Vector3(-0.21, 1.41, 0.0), "radius": 0.1},
			{"bone": "Neck", "center": Vector3(0, 1.52, 0.0), "radius": 0.085}]
	c["skin"] = KC.col(s.skin)
	c["skin2"] = KC.col(s.skin2, (c.skin as Color).lightened(0.25))
	# Sección del torso a una altura (la usan los accesorios que lo rodean).
	c["torso_at"] = func(y: float) -> Array: return _torso_at(c, y)
	_legs(c)
	_torso(c)
	_arms(c)
	Heads.build(c)
	Heads.tail(c)
	_hood(c)
	Props.build(c)
	c.erase("torso_at") # la lambda guarda `c`: soltarla evita un ciclo de referencias
	Dyn.add_bones(skel, c.dyn)
	# Los párpados cerrados van en una malla aparte, oculta, que el pestañeo muestra.
	var body_parts := []
	var lid_parts := []
	for p in c.parts:
		(lid_parts if p.get("layer", "") == "lids" else body_parts).append(p)
	Rig.skinned_mesh(skel, body_parts)
	if not lid_parts.is_empty():
		var lids := Rig.skinned_mesh(skel, lid_parts)
		lids.name = "Lids"
		lids.visible = false
		var blink := Blink.new()
		blink.name = "Blink"
		blink.lids = lids
		holder.add_child(blink)
	# Orden de los modificadores: primero el agarre de objetos, después el pelo.
	Carry.attach(skel, c.holds)
	Dyn.attach(skel, c.dyn, c.colliders)
	return root


# --- Piernas y calzado -----------------------------------------------------

static func _legs(c: Dictionary) -> void:
	var s: Dictionary = c.spec
	var b: Dictionary = s.bottom
	var bd: Dictionary = s.build
	var lt: float = float(bd.legs) * float(FIT.get(b.fit, 1.0))
	var pants := KC.col(b.color)
	var bare: bool = b.type in ["skirt", "mini", "shorts"]
	var skin: Color = c.skin
	var under: Color = KC.col(b.tights, skin) if bare else pants
	var short_y: float = float(b.get("length", 0.6)) if b.type == "shorts" else 2.0
	# Calcetines a la vista bajo `sock_height` cuando la pierna va descubierta.
	var sh: Dictionary = s.shoes
	var socks := String(sh.get("socks", ""))
	var sock_y: float = float(sh.get("sock_height", 0.28)) if socks != "" else -1.0
	for sd in [1.0, -1.0]:
		var side := "Left" if sd > 0 else "Right"
		var up := side + "UpperLeg"
		var lo := side + "LowerLeg"
		var x: float = 0.11 * sd
		# La rodilla va flanqueada por dos anillos de pesos mezclados (como en KayKit).
		var rows := [[0.96, 0.118, 0.7, up], [0.8, 0.114, 0.92, up], [0.63, 0.102, 1.0, up], [0.55, 0.096, 1.0, [up, lo, 0.25]],
				[0.48, 0.094, 0.9, [up, lo, 0.5]], [0.41, 0.091, 1.0, [up, lo, 0.75]], [0.27, 0.084, 1.0, lo], [0.15, 0.076, 0.9, lo],
				[0.09, 0.078, 0.7, lo]]
		var rings := []
		var bones := []
		var shorts: bool = b.type == "shorts"
		var leg_rows := rows.duplicate()
		if shorts:
			# Bajo el short la pierna conserva su grosor (el ancho va en el tubo del short).
			lt = float(bd.legs)
		if sock_y > 0.0 and bare:
			leg_rows.append([sock_y, lerpf(0.084, 0.076, clampf((0.27 - sock_y) / 0.12, 0.0, 1.0)), 0.95, lo])
			leg_rows.append([sock_y + 0.012, lerpf(0.084, 0.076, clampf((0.27 - sock_y) / 0.12, 0.0, 1.0)), 1.0, lo])
			leg_rows.sort_custom(func(p, q): return float(p[0]) > float(q[0]))
		for row in leg_rows:
			var y: float = row[0]
			var rad: float = float(row[1]) * lt
			var color: Color = pants if (shorts and y > short_y) else under
			if bare and y <= sock_y + 0.001:
				color = KC.col(socks)
				rad += 0.006
			rings.append(KC.rc(Vector3(x * (0.93 if y > 0.9 else 1.0), y, 0.0), rad, rad, rad, color, row[2]))
			bones.append(row[3])
		KC.loft(c, up, rings, 8, null, {}, bones)
		if shorts:
			# Pierna del short: tubo propio, ancho según `fit`, con basta más oscura.
			var wide: float = float(bd.legs) * float(FIT.get(b.fit, 1.0))
			var tr := []
			var tb := []
			for row in rows:
				var y: float = row[0]
				if y < short_y - 0.07:
					continue
				var yy := maxf(y, short_y)
				var rad: float = float(row[1]) * wide + 0.014 + (0.012 if yy < 0.7 else 0.0)
				tr.append(KC.r(Vector3(x * (0.93 if yy > 0.9 else 1.0), yy, 0.0), rad, rad, rad, 0.75 if is_equal_approx(yy, short_y) else row[2]))
				tb.append(row[3])
			tr.reverse()
			tb.reverse()
			KC.loft(c, up, tr, 8, pants, {"cap_shade": 0.35}, tb)
		if b.rips and bare and String(b.tights) != "":
			# Medias rotas: piel a la vista en muslo y rodilla.
			for q in ([[0.7, 0.03, 0.035], [0.5, -0.02, 0.028], [0.33, 0.02, 0.03]] if sd > 0 else [[0.62, -0.02, 0.03], [0.42, 0.02, 0.034]]):
				var ry: float = q[0]
				var rr: float = lerpf(0.116, 0.088, clampf((0.96 - ry) / 0.8, 0.0, 1.0)) * lt
				KC.disc(c, up if ry > 0.5 else lo, Vector3(x + float(q[1]), ry, rr * 0.97), Vector3(float(q[1]) * 4.0, 0, 1), q[2], 1.35, skin, 6, 0.008)
		if b.rips and not bare:
			KC.disc(c, lo, Vector3(x, 0.47, 0.092 * lt), Vector3(0, 0, 1), 0.04, 1.25, skin, 6)
			if sd > 0:
				KC.disc(c, up, Vector3(x + 0.02, 0.7, 0.106 * lt), Vector3(0, 0, 1), 0.03, 1.3, skin, 6)
		if b.cuffs and not bare:
			KC.loft(c, lo, [KC.r(Vector3(x, 0.115, 0), 0.092 * lt, 0.092 * lt, 0.092 * lt, 0.9),
					KC.r(Vector3(x, 0.175, 0), 0.092 * lt, 0.092 * lt, 0.092 * lt, 1.1)], 8, pants.lightened(0.12))
		_shoe(c, side, x)
	# Pelvis (rígida a la cadera) y falda.
	var hp: float = bd.hips
	var pelvis := under if b.type in ["skirt", "mini"] else pants
	KC.loft(c, "Hips", [KC.r(Vector3(0, 0.8, 0), 0.196 * hp, 0.13, 0.128, 0.7), KC.r(Vector3(0, 0.92, 0), 0.202 * hp, 0.136, 0.13, 0.9),
			KC.r(Vector3(0, 1.02, 0), 0.19 * hp, 0.13, 0.125, 1.0)], 10, pelvis)
	if b.type in ["skirt", "mini"]:
		var hem := 0.7 if b.type == "mini" else 0.54
		var flare: float = float(b.get("flare", 1.3 if b.type == "mini" else 1.1))
		KC.loft(c, "Hips", [KC.r(Vector3(0, hem, 0), 0.2 * hp * flare, 0.15 * flare, 0.145 * flare, 0.75),
				KC.r(Vector3(0, (hem + 1.0) * 0.5, 0), 0.205 * hp * (1.0 + flare) * 0.5, 0.145, 0.14, 0.95),
				KC.r(Vector3(0, 1.01, 0), 0.196 * hp, 0.134, 0.129, 1.05)], 10, pants, {"cap_shade": 0.2})
	var top: Dictionary = s.top
	if String(b.belt) != "" and (top.tucked or top.midriff):
		var belt := KC.col(b.belt)
		KC.loft(c, "Hips", [KC.r(Vector3(0, 0.985, 0), 0.198 * hp, 0.137, 0.132, 0.9), KC.r(Vector3(0, 1.03, 0), 0.196 * hp, 0.136, 0.131, 1.05)],
				10, belt)
		KC.box(c, "Hips", Vector3(0, 1.008, 0.14), Vector3(0.05, 0.04, 0.012), Color("c9ccd2"))


static func _shoe(c: Dictionary, side: String, x: float) -> void:
	var sh: Dictionary = c.spec.shoes
	var kind: String = sh.type
	var color := KC.col(sh.color)
	var sole := KC.col(sh.sole, color.darkened(0.3))
	var foot := side + "Foot"
	var shin := side + "LowerLeg"
	var z := {"axis": "z"}
	# [largo adelante, ancho, alto empeine, alto suela, punta (ancho relativo)]
	var m := {"sneaker": [0.26, 0.092, 0.125, 0.045, 0.74], "dress": [0.27, 0.08, 0.095, 0.024, 0.5],
			"boot": [0.26, 0.096, 0.14, 0.05, 0.76], "combat": [0.27, 0.102, 0.15, 0.065, 0.8], "riding": [0.27, 0.088, 0.12, 0.03, 0.56],
			"heel": [0.22, 0.068, 0.08, 0.016, 0.45], "flat": [0.25, 0.076, 0.075, 0.02, 0.6]}
	var d: Array = m.get(kind, m.sneaker)
	var len: float = d[0]
	var w: float = d[1]
	var top: float = d[2]
	var sh_h: float = d[3]
	var back := -0.105
	var e3 := {"e": 2.6}
	KC.loft(c, foot, [KC.r(Vector3(x, sh_h + top * 0.45, back), w * 0.78, top * 0.5, top * 0.45, 0.85, e3),
			KC.r(Vector3(x, sh_h + top * 0.5, back + 0.05), w * 0.95, top * 0.6, top * 0.5, 1.0, e3),
			KC.r(Vector3(x, sh_h + top * 0.42, 0.02), w, top * 0.5, top * 0.42, 1.0, e3),
			KC.r(Vector3(x, sh_h + top * 0.3, len * 0.55), w, top * 0.32, top * 0.3, 1.05, e3),
			KC.r(Vector3(x, sh_h + top * 0.2, len), w * float(d[4]), top * 0.16, top * 0.2, 0.95, e3)], 8, color, z)
	if String(sh.get("toe", "")) != "":
		# Puntera de otro color (zapatilla de puntera blanca).
		KC.loft(c, foot, [KC.r(Vector3(x, sh_h + top * 0.28, len * 0.62), w * 1.02, top * 0.33, top * 0.31, 0.95, e3),
				KC.r(Vector3(x, sh_h + top * 0.2, len + 0.006), w * float(d[4]) + 0.004, top * 0.18, top * 0.22, 1.05, e3)], 8, KC.col(sh.toe), z)
	if kind == "heel":
		KC.box(c, foot, Vector3(x, 0.04, back + 0.02), Vector3(0.035, 0.08, 0.035), sole)
	else:
		var e5 := {"e": 4.0}
		KC.loft(c, foot, [KC.r(Vector3(x, sh_h * 0.5, back - 0.008), w * 0.82, sh_h * 0.5, sh_h * 0.5, 1.0, e5),
				KC.r(Vector3(x, sh_h * 0.5, 0.03), w + 0.008, sh_h * 0.5, sh_h * 0.5, 1.0, e5),
				KC.r(Vector3(x, sh_h * 0.5, len + 0.012), w * float(d[4]) + 0.006, sh_h * 0.5, sh_h * 0.5, 1.0, e5)], 8, sole,
				z.merged({"paint": 0.0}))
	if kind in ["boot", "combat"]:
		var tall := 0.36 if kind == "combat" else 0.28
		KC.loft(c, shin, [KC.r(Vector3(x, 0.1, 0.0), 0.094, 0.097, 0.094, 0.85), KC.r(Vector3(x, tall, 0.0), 0.1, 0.102, 0.1, 1.05)],
				8, color, {"cap_shade": 0.25})
	elif kind == "riding":
		# Bota de montar: caña lisa y lustrada hasta bajo la rodilla, sin cordones.
		KC.loft(c, shin, [KC.r(Vector3(x, 0.09, -0.004), 0.086, 0.094, 0.092, 0.85), KC.r(Vector3(x, 0.26, -0.004), 0.094, 0.098, 0.1, 1.0),
				KC.r(Vector3(x, 0.44, -0.004), 0.102, 0.104, 0.108, 1.12)], 8, color, {"cap_shade": 0.3, "top_light": 0.3})
	if kind in ["sneaker", "boot", "combat"]:
		var lace := KC.col(sh.accent, sole)
		for k in 3:
			var lz := 0.0 + k * 0.035
			var ly := sh_h + top * (0.98 - k * 0.14)
			KC.seg(c, foot, Vector3(x - w * 0.42, ly, lz), Vector3(x + w * 0.42, ly + 0.004, lz + 0.012), [[0.0, 0.006], [1.0, 0.006]],
					4, 1.0, lace, KC.FLAT)


# --- Torso y prenda superior -------------------------------------------------

## Sección del torso a la altura y: [semiancho, frente, atrás].
static func _torso_at(c: Dictionary, y: float) -> Array:
	var bd: Dictionary = c.spec.build
	var g: float = bd.girth
	var belly: float = bd.belly
	var loose: float = c.spec.top.loose
	var rows := [[0.78, 0.19, 0.128, 0.124], [0.86, 0.196, 0.132, 0.126], [1.04, 0.19, 0.13, 0.124], [1.13, 0.192, 0.132, 0.126],
			[1.22, 0.2, 0.136, 0.13], [1.32, 0.212, 0.14, 0.132], [1.4, 0.208, 0.132, 0.13], [1.455, 0.15, 0.105, 0.108],
			[1.5, 0.085, 0.07, 0.074]]
	var out := [0.19, 0.13, 0.124]
	for i in rows.size() - 1:
		if y >= rows[i][0] and y <= rows[i + 1][0]:
			var t: float = (y - float(rows[i][0])) / (float(rows[i + 1][0]) - float(rows[i][0]))
			out = [lerpf(rows[i][1], rows[i + 1][1], t), lerpf(rows[i][2], rows[i + 1][2], t), lerpf(rows[i][3], rows[i + 1][3], t)]
	var sh: float = lerpf(1.0, float(bd.shoulders), clampf((y - 1.2) / 0.2, 0.0, 1.0))
	var bump := belly * exp(-pow((y - 1.08) / 0.17, 2.0))
	var taper := 1.0 if y < 1.42 else 0.0
	return [out[0] * g * sh + loose * taper + bump * 0.35, out[1] * g + loose * taper + bump, out[2] * g + loose * taper + bump * 0.2]


static func _torso(c: Dictionary) -> void:
	var s: Dictionary = c.spec
	var top: Dictionary = s.top
	var color := KC.col(top.color)
	var trim := KC.col(top.trim, color.darkened(0.22))
	var skin: Color = c.skin
	var hem: float = 1.0 if top.tucked else float(top.hem)
	var ys := [hem, 0.94, 1.04, 1.13, 1.22, 1.32, 1.4, 1.455, 1.5]
	var bare_y: float = top.strapless
	if bare_y > 0.0:
		ys.append(bare_y)
		ys.append(bare_y + 0.006)
		ys.sort()
	var rings := []
	var bones := []
	for y in ys:
		if y < hem - 0.001:
			continue
		var t := _torso_at(c, y)
		var shade := 0.72 if is_equal_approx(y, hem) else (0.9 if y < 1.1 else (1.08 if y < 1.42 else 0.8))
		var colr := color
		if bare_y > 0.0 and y > bare_y + 0.001:
			# Strapless: hombros y escote de piel; la prenda queda un poco más afuera.
			colr = skin
			t = [float(t[0]) - float(top.loose), float(t[1]) - float(top.loose), float(t[2]) - float(top.loose)]
		rings.append(KC.rc(Vector3(0, y, 0.004), t[0], t[1], t[2], colr, shade))
		bones.append("Hips" if y < 1.0 else (["Hips", "Spine", 0.5] if y < 1.08 else ("Spine" if y < 1.18 else (["Spine", "Chest", 0.5] if y < 1.26 else "Chest"))))
	KC.loft(c, "Spine", rings, 10, null, {"cap_shade": 0.2}, bones)
	if top.midriff:
		# Panza al aire: piel entre el pantalón y la prenda corta.
		var mr := []
		var mb := []
		for y in [0.98, 1.08, hem + 0.02]:
			var t := _torso_at(c, y)
			mr.append(KC.r(Vector3(0, y, 0.004), t[0] - 0.014, t[1] - 0.014, t[2] - 0.012, 0.95))
			mb.append("Hips" if y < 1.0 else "Spine")
		KC.loft(c, "Spine", mr, 10, c.skin2 if s.species != "human" else skin, {}, mb)
	if top.band:
		var t := _torso_at(c, hem)
		KC.loft(c, "Hips" if hem < 1.0 else "Spine", [KC.r(Vector3(0, hem - 0.025, 0.004), t[0] - 0.006, t[1] - 0.006, t[2] - 0.006, 0.8),
				KC.r(Vector3(0, hem + 0.035, 0.004), t[0] + 0.004, t[1] + 0.004, t[2] + 0.004, 1.0)], 10, trim)
	var zf := func(y: float, lift := 0.004) -> float:
		return 0.004 + float(_torso_at(c, y)[1]) + lift
	if top.open:
		# Frente abierto: panel interior de cuello a ruedo, y solapas.
		var inner := KC.col(top.inner)
		# Cerrada (terno abotonado): la V llega solo hasta el primer botón.
		var bottom := 1.24 if top.closed else maxf(hem + 0.02, 0.9)
		var pr := []
		for y in [bottom, 1.1, 1.25, 1.38, 1.45]:
			var w := lerpf(0.045, 0.085, clampf((y - bottom) / (1.45 - bottom), 0.0, 1.0))
			pr.append(KC.r(Vector3(0, y, zf.call(y, -0.006)), w, 0.012, 0.02, 0.95 if y < 1.4 else 0.8, {"e": 4.0}))
		KC.loft(c, "Chest", pr, 6, inner, {"cap_shade": 0.9}, ["Spine", "Spine", "Chest", "Chest", "Chest"])
		if top.lapels:
			for sd in [1.0, -1.0]:
				KC.seg(c, "Chest", Vector3(0.1 * sd, 1.45, zf.call(1.45, 0.0) - 0.01), Vector3(0.05 * sd, 1.24, zf.call(1.24, 0.008)),
						[[0.0, 0.045, 1.0], [0.6, 0.04, 1.05], [1.0, 0.006, 0.9]], 4, 0.3, trim, {"paint": 0.0})
		if top.closed:
			for by in [1.19, 1.07]:
				KC.disc(c, "Spine", Vector3(0.012, by, zf.call(by, 0.006)), Vector3(0, 0, 1), 0.014, 1.0, color.darkened(0.5), 6, 0.008)
		if top.zipper:
			KC.seg(c, "Chest", Vector3(0.062, 1.4, zf.call(1.4, 0.01)), Vector3(0.05, 0.95, zf.call(0.95, 0.01)), [[0.0, 0.006], [1.0, 0.006]],
					4, 1.0, Color("c9ccd2"), KC.FLAT)
		if top.get("biker", false):
			# Chaqueta motoquera: charreteras, cinturón con hebilla en el ruedo,
			# cierre de bolsillo y un imperdible en la solapa.
			var metal := Color("c9ccd2")
			for sd in [1.0, -1.0]:
				KC.box(c, "Chest", Vector3(0.175 * sd, 1.452, 0.0), Vector3(0.1, 0.014, 0.06), trim, {"paint": 0.0})
				KC.disc(c, "Chest", Vector3(0.14 * sd, 1.462, 0.0), Vector3(0, 1, 0), 0.012, 1.0, metal, 6, 0.008)
				KC.seg(c, "Spine", Vector3(0.1 * sd, 1.1, zf.call(1.1, 0.012)), Vector3(0.16 * sd, 1.06, zf.call(1.06, 0.006) - 0.02), [[0.0, 0.006], [1.0, 0.006]],
						4, 1.0, metal, KC.FLAT)
			var th := _torso_at(c, hem + 0.03)
			KC.loft(c, "Hips" if hem < 1.0 else "Spine", [KC.r(Vector3(0, hem, 0.004), float(th[0]) + 0.006, float(th[1]) + 0.006, float(th[2]) + 0.006, 0.85),
					KC.r(Vector3(0, hem + 0.05, 0.004), float(th[0]) + 0.008, float(th[1]) + 0.008, float(th[2]) + 0.008, 1.0)], 10, trim)
			KC.box(c, "Hips" if hem < 1.0 else "Spine", Vector3(-0.07, hem + 0.025, zf.call(hem + 0.03, 0.012)), Vector3(0.06, 0.05, 0.014), metal, {"paint": 0.0})
			KC.seg(c, "Chest", Vector3(-0.115, 1.34, zf.call(1.34, 0.014)), Vector3(-0.07, 1.3, zf.call(1.3, 0.016)), [[0.0, 0.005], [1.0, 0.005]], 4, 1.0, metal, KC.FLAT)
			KC.disc(c, "Chest", Vector3(-0.118, 1.343, zf.call(1.34, 0.016)), Vector3(0, 0, 1), 0.009, 1.0, metal, 5, 0.006)
	if top.zipper and not top.open:
		# Cierre al centro de una prenda cerrada, del ruedo al cuello.
		var zp := []
		var zb := []
		for y in [hem + 0.02, 1.1, 1.25, 1.4, 1.46]:
			zp.append(Vector3(0, y, zf.call(y, 0.006)))
			zb.append("Hips" if y < 1.0 else ("Spine" if y < 1.2 else "Chest"))
		KC.sweep(c, "Chest", zp, 0.006, 4, color.darkened(0.5), KC.FLAT, zb)
	if String(top.buttons) != "" and not top.open:
		# Botonadura al centro de una prenda cerrada (guerrera).
		var bc := KC.col(top.buttons)
		for k in 5:
			var by := lerpf(1.4, hem + 0.07, k / 4.0)
			KC.disc(c, "Chest" if by > 1.22 else ("Spine" if by > 1.0 else "Hips"), Vector3(0, by, zf.call(by, 0.004)), Vector3(0, 0, 1), 0.016, 1.0,
					bc, 6, 0.01)
	if top.flaps:
		# Bolsillos de pecho: parche apenas más oscuro, tapa con punta y botón.
		var bc := KC.col(top.buttons, color.darkened(0.5))
		for sd in [1.0, -1.0]:
			var px: float = 0.105 * sd
			KC.box(c, "Chest", Vector3(px, 1.26, zf.call(1.26, -0.004)), Vector3(0.1, 0.11, 0.012), color.darkened(0.08), {"paint": 0.0})
			KC.seg(c, "Chest", Vector3(px - 0.055, 1.325, zf.call(1.325, 0.006)), Vector3(px + 0.055, 1.325, zf.call(1.325, 0.006)),
					[[0.0, 0.016], [0.5, 0.024], [1.0, 0.016]], 4, 0.4, color.darkened(0.2), {"paint": 0.0})
			KC.disc(c, "Chest", Vector3(px, 1.305, zf.call(1.305, 0.016)), Vector3(0, 0, 1), 0.011, 1.0, bc, 6, 0.008)
	if top.collar:
		var cc := KC.col(top.inner) if top.open else color.lightened(0.06)
		for sd in [1.0, -1.0]:
			KC.seg(c, "Chest", Vector3(0.012 * sd, 1.5, 0.085), Vector3(0.075 * sd, 1.44, zf.call(1.44, 0.004)),
					[[0.0, 0.02], [0.5, 0.04], [1.0, 0.012]], 4, 0.35, cc, {"paint": 0.0})
	if String(top.tie) != "":
		# Corbata: hoja plana pegada a la camisa que se ensancha hacia abajo y
		# termina en punta (o se mete bajo el terno cerrado), y nudo abultado.
		var tie := KC.col(top.tie)
		var rows := [[1.24, 0.04, 1.0], [1.36, 0.032, 1.05], [1.425, 0.022, 1.1]] if top.closed else \
				[[1.075, 0.004, 0.85], [1.11, 0.05, 0.9], [1.2, 0.045, 1.0], [1.36, 0.032, 1.05], [1.425, 0.022, 1.1]]
		var tr := []
		var tb := []
		for q in rows:
			var y: float = q[0]
			tr.append(KC.r(Vector3(0, y, zf.call(y, 0.01)), q[1], 0.006, 0.006, q[2], {"e": 4.0}))
			tb.append("Spine" if y < 1.18 else (["Spine", "Chest", 0.5] if y < 1.26 else "Chest"))
		KC.loft(c, "Chest", tr, 6, tie, {"cap_shade": 0.8, "top_light": 0.1}, tb)
		KC.loft(c, "Chest", [KC.r(Vector3(0, 1.418, zf.call(1.42, 0.012)), 0.02, 0.012, 0.01, 0.8),
				KC.r(Vector3(0, 1.45, zf.call(1.45, 0.016)), 0.03, 0.016, 0.012, 1.0),
				KC.r(Vector3(0, 1.478, zf.call(1.47, 0.012)), 0.026, 0.012, 0.01, 1.1)], 6, tie.darkened(0.08))
	if top.pocket:
		KC.loft(c, "Spine", [KC.r(Vector3(0, hem + 0.05, zf.call(hem + 0.05, -0.012)), 0.15, 0.03, 0.012, 0.6, {"e": 3.0}),
				KC.r(Vector3(0, hem + 0.14, zf.call(hem + 0.14, -0.012)), 0.145, 0.036, 0.012, 1.0, {"e": 3.0}),
				KC.r(Vector3(0, hem + 0.24, zf.call(hem + 0.24, -0.012)), 0.105, 0.02, 0.012, 1.05, {"e": 3.0})], 6, color)
		for sd in [1.0, -1.0]:
			KC.seg(c, "Spine", Vector3(0.11 * sd, hem + 0.235, zf.call(hem + 0.23, 0.014)), Vector3(0.15 * sd, hem + 0.07, zf.call(hem + 0.07, 0.022)),
					[[0.0, 0.009], [1.0, 0.009]], 4, 0.6, color.darkened(0.6), KC.FLAT)
	if String(top.hoops) != "":
		# Chaleco reflectante: dos franjas horizontales alrededor del torso.
		var hc := KC.col(top.hoops)
		for hy in [1.08, 1.24]:
			if hy < hem + 0.04:
				continue
			var t0 := _torso_at(c, hy - 0.025)
			var t1 := _torso_at(c, hy + 0.025)
			KC.loft(c, "Spine" if hy < 1.2 else "Chest", [KC.r(Vector3(0, hy - 0.025, 0.004), t0[0] + 0.006, t0[1] + 0.006, t0[2] + 0.006, 0.95),
					KC.r(Vector3(0, hy + 0.025, 0.004), t1[0] + 0.006, t1[1] + 0.006, t1[2] + 0.006, 1.1)], 10, hc, {"paint": 0.0, "top_light": 0.3})
	if String(top.pouches) != "":
		# Chaleco táctico: fila de bolsillos al frente y porta-radio en el pecho.
		var pc := KC.col(top.pouches)
		for k in 3:
			var px := (k - 1) * 0.085
			KC.box(c, "Spine", Vector3(px, 1.07, zf.call(1.07, 0.012)), Vector3(0.07, 0.085, 0.035), pc, {"e": 5.0})
		KC.box(c, "Chest", Vector3(-0.1, 1.34, zf.call(1.34, 0.01)), Vector3(0.06, 0.08, 0.03), pc, {"e": 5.0})
		KC.seg(c, "Chest", Vector3(-0.115, 1.38, zf.call(1.38, 0.03)), Vector3(-0.115, 1.45, zf.call(1.38, 0.03)), [[0.0, 0.007], [1.0, 0.006]], 4,
				1.0, Color("1a1a1c"), KC.FLAT)
	if top.cords:
		for sd in [1.0, -1.0]:
			KC.seg(c, "Chest", Vector3(0.04 * sd, 1.46, zf.call(1.45, 0.0)), Vector3(0.046 * sd, 1.25, zf.call(1.25, 0.008)),
					[[0.0, 0.0065], [1.0, 0.0065]], 4, 1.0, trim, {"paint": 0.0})
			KC.seg(c, "Chest", Vector3(0.046 * sd, 1.26, zf.call(1.25, 0.008)), Vector3(0.047 * sd, 1.225, zf.call(1.22, 0.01)),
					[[0.0, 0.01], [1.0, 0.009]], 5, 1.0, color.darkened(0.7), KC.FLAT)
	if top.stand:
		# Cuello alto de chaqueta deportiva, abierto al frente por el cierre.
		KC.loft(c, "Chest", [KC.r(Vector3(0, 1.44, 0.0), 0.1, 0.098, 0.096, 0.85), KC.r(Vector3(0, 1.5, 0.004), 0.084, 0.082, 0.082, 1.0),
				KC.r(Vector3(0, 1.57, 0.008), 0.08, 0.078, 0.078, 1.1)], 10, color)
		KC.loft(c, "Chest", [KC.r(Vector3(0, 1.555, 0.008), 0.081, 0.079, 0.079, 1.0), KC.r(Vector3(0, 1.575, 0.008), 0.081, 0.079, 0.079, 1.0)], 10, trim)
	if bare_y > 0.0:
		# Borde superior del strapless: un ribete apenas más grueso.
		var t := _torso_at(c, bare_y)
		KC.loft(c, "Chest", [KC.r(Vector3(0, bare_y - 0.02, 0.004), t[0] + 0.002, t[1] + 0.002, t[2] + 0.002, 0.95),
				KC.r(Vector3(0, bare_y + 0.004, 0.004), t[0] + 0.004, t[1] + 0.004, t[2] + 0.004, 1.1)], 10, color)
	if top.roll:
		KC.loft(c, "Chest", [KC.r(Vector3(0, 1.47, 0.0), 0.095, 0.09, 0.09, 0.85), KC.r(Vector3(0, 1.54, 0.004), 0.08, 0.078, 0.078, 1.05)], 8, color)
	if String(top.pattern) == "argyle":
		var pc := KC.col(top.pattern_color, color.lightened(0.25))
		for k in 6:
			var px := (k % 3 - 1) * 0.085
			var py := 1.08 + (k / 3) * 0.13
			KC.disc(c, "Spine" if py < 1.15 else "Chest", Vector3(px, py, zf.call(py, 0.004)), Vector3(0, 0, 1), 0.035, 1.5, pc if k % 2 == 0 else trim, 4)
	elif String(top.pattern) == "dots":
		var cols := [Color("e0b040"), Color("d06070"), Color("f0ece0")]
		for k in 5:
			var py := 1.42 - k * 0.075
			KC.disc(c, "Chest" if py > 1.2 else "Spine", Vector3(((k * 37) % 5 - 2) * 0.014, py, zf.call(py, 0.0) + 0.012), Vector3(0, 0, 1),
					0.014, 1.0, cols[k % 3], 4)
	if float(top.tails) > 0.0:
		# Faldón de abrigo: una pieza por muslo (acompaña la pierna) y espalda.
		var low: float = top.tails
		for sd in [1.0, -1.0]:
			var up := ("Left" if sd > 0 else "Right") + "UpperLeg"
			KC.loft(c, up, [KC.r(Vector3(0.125 * sd, low, -0.01), 0.125, 0.15, 0.15, 0.7), KC.r(Vector3(0.115 * sd, hem + 0.03, -0.004), 0.11, 0.142, 0.14, 0.95)],
					8, color, {"cap_shade": 0.2})
	if top.sleeve == "none" and top.open:
		# Sisa del chaleco: hombrera corta del color de la prenda.
		for sd in [1.0, -1.0]:
			KC.loft(c, "Chest", [KC.r(Vector3(0.225 * sd, 1.36, 0.0), 0.062, 0.1, 0.098, 0.8), KC.r(Vector3(0.215 * sd, 1.46, 0.0), 0.05, 0.09, 0.09, 1.05)],
					8, color, {"cap_shade": 0.25})
	# Cuello (piel).
	KC.loft(c, "Neck", [KC.r(Vector3(0, 1.44, 0.0), 0.062, 0.06, 0.06, 0.75), KC.r(Vector3(0, 1.6, 0.012), 0.058, 0.056, 0.056, 0.6)], 8, skin)


# --- Brazos y manos ----------------------------------------------------------

static func _arms(c: Dictionary) -> void:
	var s: Dictionary = c.spec
	var top: Dictionary = s.top
	var color := KC.col(top.color)
	var trim := KC.col(top.trim, color.darkened(0.22))
	var skin: Color = c.skin
	var at: float = s.build.arms
	var sleeve: String = top.sleeve
	if String(top.arm_color) != "":
		# Prenda sin mangas sobre una camisa (chaleco de rombos, chaleco de terno).
		color = KC.col(top.arm_color)
		trim = color.darkened(0.12)
		sleeve = String(top.arm_sleeve)
	var cover_to := {"long": 0.0, "rolled": 1.07, "short": 1.26, "none": 9.0}
	var cut: float = cover_to.get(sleeve, 0.0)
	var loose: float = top.loose
	for sd in [1.0, -1.0]:
		var side := "Left" if sd > 0 else "Right"
		var up := side + "UpperArm"
		var lo := side + "LowerArm"
		var rows := [[0.2, 1.462, 0.066, up], [0.248, 1.4, 0.09, up], [0.258, 1.27, 0.084, up], [0.266, 1.17, 0.077, [up, lo, 0.25]],
				[0.27, 1.11, 0.075, [up, lo, 0.5]], [0.274, 1.05, 0.073, [up, lo, 0.75]], [0.28, 0.95, 0.067, lo], [0.284, 0.885, 0.062, lo]]
		var rings := []
		var bones := []
		for row in rows:
			var y: float = row[1]
			var clothed := y >= cut
			var rad: float = float(row[2]) * at + (loose + 0.004 if clothed else -0.006)
			var colr := color if clothed else skin
			var shade := 0.8 if y > 1.45 else (1.08 if y > 1.3 else (0.85 if absf(y - 1.11) < 0.02 else 1.0))
			if clothed and sleeve == "long" and top.cuff and y < 0.96:
				colr = trim
				shade = 0.9
			if clothed and sleeve == "long" and top.shirt_cuff and y < 0.9:
				colr = KC.col(top.inner)
			rings.append(KC.rc(Vector3(float(row[0]) * sd, y, 0.0), rad, rad, rad, colr, shade))
			bones.append(row[3])
		KC.loft(c, up, rings, 8, null, {"cap_shade": 0.3}, bones)
		var n_str: int = int(top.stripes)
		if n_str > 0 and sleeve == "long":
			# Franjas por el costado de la manga, del hombro al puño.
			for k in n_str:
				var dz := (k - (n_str - 1) * 0.5) * 0.026
				var pts := []
				var sb := []
				for row in rows:
					var y: float = row[1]
					if y < 0.96 or y > 1.45:
						continue
					var rad: float = float(row[2]) * at + loose + 0.004
					pts.append(Vector3((float(row[0]) + sqrt(maxf(rad * rad - dz * dz, 0.0))) * sd, y, dz))
					sb.append(row[3])
				KC.sweep(c, up, pts, 0.008, 4, KC.col(top.stripe_color), {"paint": 0.0}, sb)
		if sleeve == "rolled":
			KC.loft(c, lo, [KC.r(Vector3(0.272 * sd, 1.04, 0), 0.09 * at, 0.09 * at, 0.09 * at, 0.85),
					KC.r(Vector3(0.27 * sd, 1.1, 0), 0.092 * at, 0.092 * at, 0.092 * at, 1.05)], 8, trim, {"cap_shade": 0.3})
		elif sleeve == "short":
			KC.loft(c, up, [KC.r(Vector3(0.258 * sd, 1.25, 0), 0.098 * at, 0.098 * at, 0.098 * at, 0.8),
					KC.r(Vector3(0.256 * sd, 1.29, 0), 0.096 * at, 0.096 * at, 0.096 * at, 1.0)], 8, trim, {"cap_shade": 0.25})
		Heads.hand(c, side, sd)


# --- Capucha -------------------------------------------------------------------

static func _hood(c: Dictionary) -> void:
	var top: Dictionary = c.spec.top
	var mode: String = top.hood
	if mode == "none":
		return
	var color := KC.col(top.color)
	var h: Dictionary = c.head
	if mode == "down":
		# Rollo grueso alrededor del cuello (más alto atrás) y bolsa sobre la espalda.
		var ring := []
		var radii := []
		var n := 12
		for i in n + 1:
			var a := TAU * i / n
			var back := 0.5 - 0.5 * cos(a)
			ring.append(Vector3(sin(a) * (0.125 + 0.03 * back), 1.47 + 0.035 * back, cos(a) * (0.1 + 0.05 * back) - 0.01))
			radii.append(0.04 + 0.03 * back)
		KC.sweep(c, "Chest", ring, radii, 6, color)
		KC.loft(c, "Chest", [KC.r(Vector3(0, 1.5, -0.19), 0.14, 0.05, 0.04, 1.08), KC.r(Vector3(0, 1.4, -0.215), 0.16, 0.06, 0.05, 1.0),
				KC.r(Vector3(0, 1.28, -0.2), 0.13, 0.05, 0.045, 0.8), KC.r(Vector3(0, 1.22, -0.18), 0.06, 0.03, 0.03, 0.65)], 8, color)
		return
	# Puesta: una pieza con grosor, abierta alrededor de la cara y cerrada arriba,
	# que baja hasta los hombros (anillo compartido en el cuello: Head / Chest).
	var w: float = float(h.w) * 1.2
	var top_y: float = float(h.top) + 0.05
	var cy: float = h.cy
	var fr: float = float(h.front) * 1.12
	var bk: float = float(h.back) * 1.16
	var arc := func(o: float) -> Vector2:
		return Vector2(PI * 0.5 + o, PI * 0.5 - o + TAU)
	var joint := KC.r(Vector3(0, 1.53, -0.02), w * 0.74, fr * 0.6, bk * 0.72, 0.7, {"arc": arc.call(0.35)})
	var span := top_y - 1.53
	var hood := [joint,
			KC.r(Vector3(0, 1.53 + span * 0.16, -0.02), w * 0.9, fr * 0.85, bk * 0.9, 0.9, {"arc": arc.call(0.72)}),
			KC.r(Vector3(0, cy - span * 0.06, -0.02), w, fr, bk, 1.0, {"arc": arc.call(0.86)}),
			KC.r(Vector3(0, cy + span * 0.16, -0.02), w, fr, bk, 1.05, {"arc": arc.call(0.8)}),
			KC.r(Vector3(0, top_y - span * 0.22, -0.02), w * 0.9, fr * 0.96, bk * 0.95, 1.1, {"arc": arc.call(0.5)}),
			KC.r(Vector3(0, top_y - span * 0.1, -0.03), w * 0.68, fr * 0.78, bk * 0.8, 1.15, {"arc": arc.call(0.0)}),
			KC.r(Vector3(0, top_y - span * 0.02, -0.04), w * 0.36, fr * 0.42, bk * 0.5, 1.2, {"arc": arc.call(0.0)}),
			KC.r(Vector3(0, top_y + 0.02, -0.05), 0.012, 0.012, 0.012, 1.2, {"arc": arc.call(0.0)})]
	var o := {"arc": arc.call(0.7), "thickness": 0.03, "inner_shade": 0.12}
	KC.loft(c, "Head", hood, 12, color, o)
	KC.loft(c, "Chest", [KC.r(Vector3(0, 1.4, 0.0), 0.215, 0.15, 0.15, 0.7, {"arc": arc.call(0.25)}),
			KC.r(Vector3(0, 1.46, -0.01), w * 0.8, fr * 0.66, bk * 0.76, 0.9, {"arc": arc.call(0.3)}), joint], 12, color, o)
