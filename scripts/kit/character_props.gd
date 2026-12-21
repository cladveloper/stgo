extends RefCounted
## Accesorios de personajes para character_kit.gd: objetos en la mano (`props`),
## armas (`weapon`) y cosas que se llevan puestas (`extras`).
##
## Los objetos de mano no van "pegados" a un brazo colgando: cada tipo define una
## POSE DE AGARRE del brazo (HOLDS) y, si corresponde, una POSE DE USO (tomar un
## sorbo, leer, mirar la hora). La geometría se dibuja como debe verse CON el
## brazo en la pose de agarre, en ejes del mundo y relativa al punto de agarre
## de la mano; `_to_rest` la lleva a la pose de reposo para que, al posar el
## brazo, quede derecha. Las poses las aplica scripts/character/prop_carry.gd.
##
## props:  "briefcase", "handbag", "lunchbox", "coffee", "folder", "notebook",
##         "clipboard", "papers", "cane", "rifle", "radio", "baton" (texto = mano derecha; o
##         {"type": "coffee", "hand": "L"})
## weapon: "bat", "knife", "pipe", "stones", "cane", "bottle" (mano derecha)
## extras: "backpack", "messenger", "lanyard", "chain", "choker", "watch", "studs",
##         "sash" (banda terciada; colors = franjas de arriba abajo), "pearls",
##         "tattoo" (brazalete en el antebrazo derecho), "wallet_chain" (cadena de
##         billetera en la cadera izquierda), "ring_belt" (cinturón con argolla y
##         correa colgante con hueso dinámico; "y" = altura), "belt" (cinturón por
##         fuera de la prenda con hebilla; "y", "color", "buckle")
##
## Para agregar un objeto: una entrada en HOLDS (pose) y una rama en `_shape`.

const KC := preload("res://scripts/kit/kit_common.gd")

## Muñeca (hueso Hand) y centro del agarre de la mano, en reposo, lado +X.
const WRIST := Vector3(0.285, 0.87, 0)
const GRIP := Vector3(0.002, -0.085, 0.012)

## Poses en grados (como los clips) para el brazo DERECHO; el izquierdo se
## refleja. `arm`: brazo y antebrazo de agarre. `use`: pose de uso; "Head" se
## suma a la cabeza. every = segundos entre usos [mín, máx].
const HOLDS := {
	"coffee": {"arm": [Vector3(-18, 0, -4), Vector3(-98, 0, 0)],
		"use": {"arm": [Vector3(-78, 0, -16), Vector3(-118, 0, 0)], "Head": Vector3(-14, 0, 0)}, "use_time": 2.0, "every": [5.0, 11.0]},
	"folder": {"arm": [Vector3(-8, 0, -10), Vector3(-122, 0, 0)],
		"use": {"arm": [Vector3(-26, 0, -8), Vector3(-104, 0, 0)], "Head": Vector3(20, -14, 0)}, "use_time": 2.4, "every": [9.0, 18.0]},
	"notebook": {"arm": [Vector3(-8, 0, -10), Vector3(-122, 0, 0)],
		"use": {"arm": [Vector3(-30, 0, -8), Vector3(-100, 0, 0)], "Head": Vector3(22, -14, 0)}, "use_time": 2.6, "every": [7.0, 14.0]},
	"clipboard": {"arm": [Vector3(-10, 0, -10), Vector3(-116, 0, 0)],
		"use": {"arm": [Vector3(-32, 0, -8), Vector3(-98, 0, 0)], "Head": Vector3(24, -14, 0)}, "use_time": 3.0, "every": [5.0, 10.0]},
	"papers": {"arm": [Vector3(-8, 0, -10), Vector3(-120, 0, 0)],
		"use": {"arm": [Vector3(-28, 0, -8), Vector3(-102, 0, 0)], "Head": Vector3(22, -14, 0)}, "use_time": 2.6, "every": [8.0, 16.0]},
	"briefcase": {"arm": [Vector3(2, 0, -5), Vector3(-6, 0, 0)]},
	"handbag": {"arm": [Vector3(-4, 0, -8), Vector3(-34, 0, 0)]},
	"lunchbox": {"arm": [Vector3(2, 0, -5), Vector3(-6, 0, 0)]},
	"cane": {"arm": [Vector3(-22, 0, -8), Vector3(-26, 0, 0)]},
	# Radio portátil a la altura del pecho; cada tanto se la acerca a la boca.
	"radio": {"arm": [Vector3(-14, 0, -6), Vector3(-92, 0, 0)],
		"use": {"arm": [Vector3(-60, 0, -14), Vector3(-122, 0, 0)], "Head": Vector3(6, -10, 0)}, "use_time": 1.8, "every": [6.0, 14.0]},
	# Luma (bastón policial) colgando de la mano, a lo largo de la pierna.
	"baton": {"arm": [Vector3(-4, 0, -6), Vector3(-10, 0, 0)]},
	# Carabina con bayoneta en posición de descanso: vertical junto al pie, culata en el suelo.
	"rifle": {"arm": [Vector3(-8, 0, -6), Vector3(-14, 0, 0)]},
	# Armas (las ratas sueltan el agarre al atacar: el arma sigue a la mano).
	"bat": {"arm": [Vector3(-36, 0, -12), Vector3(-132, 0, 0)]},
	"pipe": {"arm": [Vector3(-12, 0, -14), Vector3(-52, 0, 0)]},
	"knife": {"arm": [Vector3(-16, 0, -10), Vector3(-72, 0, 0)]},
	"stones": {"arm": [Vector3(-12, 0, -8), Vector3(-64, 0, 0)]},
	"bottle": {"arm": [Vector3(-6, 0, -8), Vector3(-30, 0, 0)]},
	# Sin objeto: mirar el reloj de la muñeca izquierda (solo uso).
	"watch": {"arm": [], "use": {"arm": [Vector3(-46, 30, -14), Vector3(-112, 0, 0)], "Head": Vector3(22, 16, 0)}, "use_time": 2.2, "every": [10.0, 20.0]},
}


static func build(c: Dictionary) -> void:
	c["holds"] = []
	var used := {}
	var items: Array = c.spec.props.duplicate()
	if String(c.spec.get("weapon", "")) != "":
		items.append({"type": c.spec.weapon, "hand": "R"})
	for item in items:
		var d: Dictionary = item if item is Dictionary else {"type": item}
		var left := String(d.get("hand", "R")) == "L"
		used["L" if left else "R"] = true
		_prop(c, d, left)
	for item in c.spec.extras:
		var d: Dictionary = item if item is Dictionary else {"type": item}
		_extra(c, d)
		if String(d.type) == "watch" and not used.has("L"):
			c.holds.append(_hold_spec("watch", true))


## Pose de agarre y de uso de un tipo, lista para prop_carry.gd.
static func _hold_spec(kind: String, left: bool) -> Dictionary:
	var h: Dictionary = HOLDS[kind]
	var side := "Left" if left else "Right"
	var out := {"bones": {}, "use": {}, "use_time": h.get("use_time", 1.8), "every": h.get("every", [5.0, 11.0])}
	var names := [side + "UpperArm", side + "LowerArm"]
	for i in (h.arm as Array).size():
		out.bones[names[i]] = _mirror(h.arm[i], left)
	if h.has("use"):
		for i in (h.use.arm as Array).size():
			out.use[names[i]] = _mirror(h.use.arm[i], left)
		if h.use.has("Head"):
			out.use["Head"] = _mirror(h.use.Head, left)
	return out


static func _mirror(v: Vector3, left: bool) -> Vector3:
	return Vector3(v.x, -v.y, -v.z) if left else v


static func _prop(c: Dictionary, d: Dictionary, left: bool) -> void:
	var kind := String(d.type)
	if not HOLDS.has(kind):
		return
	var sd := 1.0 if left else -1.0
	var bone := ("Left" if left else "Right") + "Hand"
	var spec := _hold_spec(kind, left)
	# Rotación de la mano en la pose de agarre (el reposo del rig no tiene rotaciones).
	var rot := Basis.IDENTITY
	for n in spec.bones:
		rot = rot * Basis.from_euler((spec.bones[n] as Vector3) * PI / 180.0)
	var wrist := Vector3(WRIST.x * sd, WRIST.y, WRIST.z)
	# Punto de agarre tal como queda con el brazo posado (ejes del mundo).
	var g: Vector3 = wrist + rot * Vector3(GRIP.x * sd, GRIP.y, GRIP.z)
	var from: int = c.parts.size()
	_shape(c, bone, kind, d, g, sd)
	# Del espacio "brazo posado" al reposo: al aplicar la pose queda derecho.
	var back := Transform3D(Basis.IDENTITY, wrist) * Transform3D(rot.inverse(), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -wrist)
	for i in range(from, c.parts.size()):
		c.parts[i].xform = back * c.parts[i].xform
	c.holds.append(spec)


## Geometría del objeto alrededor del punto de agarre `g`. Ejes: +Y arriba,
## +Z adelante, `sd` = lado de la mano (+1 izquierda, -1 derecha).
static func _shape(c: Dictionary, bone: String, kind: String, d: Dictionary, g: Vector3, sd: float) -> void:
	var leather := KC.col(d.get("color"), Color("6b3f22"))
	match kind:
		"briefcase":
			KC.sweep(c, bone, [g + Vector3(0, -0.07, -0.07), g + Vector3(0, 0.0, -0.05), g + Vector3(0, 0.0, 0.05), g + Vector3(0, -0.07, 0.07)],
					0.013, 4, leather.darkened(0.3))
			KC.box(c, bone, g + Vector3(0, -0.2, 0.0), Vector3(0.1, 0.27, 0.38), leather, {"e": 5.0, "segments": 4})
			KC.box(c, bone, g + Vector3(-0.052 * sd, -0.13, 0.0), Vector3(0.012, 0.04, 0.05), Color("c9a640"))
		"handbag":
			var bag := KC.col(d.get("color"), Color("2a1616"))
			KC.sweep(c, bone, [g + Vector3(0, -0.12, -0.08), g + Vector3(0, 0.0, -0.05), g + Vector3(0, 0.0, 0.05), g + Vector3(0, -0.12, 0.08)], 0.011, 4, bag)
			KC.box(c, bone, g + Vector3(0, -0.22, 0.0), Vector3(0.12, 0.21, 0.3), bag, {"e": 4.0, "segments": 6})
			KC.box(c, bone, g + Vector3(-0.062 * sd, -0.17, 0.0), Vector3(0.012, 0.03, 0.05), Color("c9a640"))
		"lunchbox":
			KC.sweep(c, bone, [g + Vector3(0, -0.05, -0.06), g + Vector3(0, 0.0, -0.04), g + Vector3(0, 0.0, 0.04), g + Vector3(0, -0.05, 0.06)], 0.011, 4, Color("3a3a40"))
			KC.box(c, bone, g + Vector3(0, -0.13, 0.0), Vector3(0.13, 0.17, 0.25), KC.col(d.get("color"), Color("c0392b")), {"e": 4.0, "segments": 6})
		"coffee":
			# Vaso de cartón con funda y tapa, envuelto por la mano.
			var p := g + Vector3(-0.016 * sd, 0.01, 0.03)
			KC.loft(c, bone, [KC.r(p + Vector3(0, -0.1, 0), 0.044, 0.044, 0.044, 0.9), KC.r(p + Vector3(0, 0.08, 0), 0.06, 0.06, 0.06, 1.05)], 8, Color("efe6d4"))
			KC.loft(c, bone, [KC.r(p + Vector3(0, -0.045, 0), 0.053, 0.053, 0.053, 0.9), KC.r(p + Vector3(0, 0.03, 0), 0.059, 0.059, 0.059, 1.0)], 8, Color("8a5a32"))
			KC.loft(c, bone, [KC.r(p + Vector3(0, 0.08, 0), 0.064, 0.064, 0.064, 1.0), KC.r(p + Vector3(0, 0.105, 0), 0.052, 0.052, 0.052, 1.1)], 8, Color("f8f6f0"))
		"folder", "notebook", "clipboard", "papers":
			# Plano contra el pecho: la mano lo sujeta por el borde de afuera.
			var ctr := g + Vector3(-0.1 * sd, -0.06, -0.035)
			if kind == "folder":
				KC.box(c, bone, ctr, Vector3(0.27, 0.34, 0.03), KC.col(d.get("color"), Color("d9762b")))
				KC.box(c, bone, ctr + Vector3(0.0, 0.01, -0.004), Vector3(0.25, 0.32, 0.03), Color("f2efe6"))
			elif kind == "notebook":
				KC.box(c, bone, ctr, Vector3(0.19, 0.25, 0.035), KC.col(d.get("color"), Color("c87ab0")))
				KC.box(c, bone, ctr + Vector3(0.09 * sd, 0, 0), Vector3(0.02, 0.25, 0.04), Color("3a3a40"))
			elif kind == "clipboard":
				KC.box(c, bone, ctr, Vector3(0.24, 0.32, 0.018), Color("8a5a32"))
				KC.box(c, bone, ctr + Vector3(0, -0.01, 0.012), Vector3(0.2, 0.26, 0.008), Color("f2efe6"))
				KC.box(c, bone, ctr + Vector3(0, 0.14, 0.016), Vector3(0.09, 0.03, 0.014), Color("b9bcc3"))
				for k in 4:
					KC.box(c, bone, ctr + Vector3(0, 0.07 - k * 0.045, 0.018), Vector3(0.15, 0.008, 0.004), Color("7a7a80"), {"paint": 0.0})
			else:
				for k in 3:
					KC.box(c, bone, ctr + Vector3(0.012 * k * sd, 0.012 * k, 0.012 * k), Vector3(0.24, 0.31, 0.012), Color("eeeadc").darkened(k * 0.05))
		"cane":
			var wood := Color("5a3e26")
			KC.sweep(c, bone, [g + Vector3(0, 0.0, -0.07), g + Vector3(0, 0.03, 0.0), g + Vector3(0, 0.0, 0.05), g + Vector3(0, -g.y + 0.02, 0.07)], 0.017, 5, wood)
		"radio":
			# Radio portátil negra con antena corta y pantalla.
			var p := g + Vector3(-0.012 * sd, 0.04, 0.02)
			KC.box(c, bone, p, Vector3(0.05, 0.14, 0.036), Color("1c1d20"), {"e": 5.0})
			KC.seg(c, bone, p + Vector3(0.012, 0.07, 0), p + Vector3(0.012, 0.15, 0), [[0.0, 0.008], [1.0, 0.005]], 4, 1.0, Color("2a2b2f"), KC.FLAT)
			KC.box(c, bone, p + Vector3(0, 0.03, 0.019), Vector3(0.036, 0.03, 0.004), Color("6f8f6a"), {"paint": 0.0})
		"baton":
			# Luma negra con empuñadura lateral, apuntando al suelo.
			var dark := Color("17171a")
			KC.seg(c, bone, g + Vector3(0, 0.07, 0), g + Vector3(0, -0.5, 0.02), [[0.0, 0.019], [1.0, 0.017]], 6, 1.0, dark)
			KC.seg(c, bone, g + Vector3(0, -0.02, 0), g + Vector3(0, -0.02, 0.09), [[0.0, 0.014], [1.0, 0.013]], 5, 1.0, dark)
		"rifle":
			# Carabina de cerrojo con bayoneta calada, parada junto al pie: culata de
			# madera en el suelo, guardamano bajo la mano, cañón y hoja hacia arriba.
			var wood := KC.col(d.get("color"), Color("6b4428"))
			var steel := Color("2a2b2f")
			var p := Vector3(g.x, 0.0, g.z + 0.03)
			var yb := 0.02
			KC.loft(c, bone, [KC.r(p + Vector3(0, yb, 0), 0.024, 0.07, 0.06, 0.8), KC.r(p + Vector3(0, yb + 0.22, -0.005), 0.022, 0.052, 0.045, 1.0),
					KC.r(p + Vector3(0, yb + 0.42, -0.01), 0.02, 0.028, 0.026, 1.05)], 6, wood)
			KC.seg(c, bone, p + Vector3(0, yb + 0.41, -0.01), p + Vector3(0, yb + 1.0, -0.006), [[0.0, 0.022], [1.0, 0.019]], 6, 1.0, wood)
			KC.seg(c, bone, p + Vector3(0, yb + 0.44, -0.03), p + Vector3(0, yb + 1.1, -0.026), [[0.0, 0.014], [1.0, 0.011]], 5, 1.0, steel, {"paint": 0.0})
			KC.seg(c, bone, p + Vector3(0, yb + 0.5, -0.03), p + Vector3(0.05 * sd, yb + 0.48, -0.04), [[0.0, 0.008], [0.8, 0.008], [1.0, 0.014]], 4, 1.0,
					steel, KC.FLAT)
			for k in 2:
				KC.seg(c, bone, p + Vector3(0, yb + 0.62 + k * 0.34, -0.02), p + Vector3(0, yb + 0.65 + k * 0.34, -0.02), [[0.0, 0.026], [1.0, 0.026]], 6,
						1.0, steel, {"paint": 0.0})
			KC.seg(c, bone, p + Vector3(0, yb + 1.08, -0.03), p + Vector3(0, yb + 1.34, -0.03), [[0.0, 0.016, 1.0], [0.8, 0.013, 1.1], [1.0, 0.002, 1.2]],
					4, 0.3, Color("c9ccd2"), {"paint": 0.0})
		"bat":
			# Bate apoyado en el hombro, con clavos en la punta.
			var dir := Vector3(0.05 * sd, 0.72, -0.69).normalized()
			var wood := KC.col(d.get("color"), Color("b98a54"))
			KC.seg(c, bone, g - dir * 0.1, g + dir * 0.66, [[0.0, 0.026, 0.8], [0.12, 0.02, 0.9], [0.45, 0.026, 1.0], [0.85, 0.045, 1.05], [1.0, 0.034, 0.95]], 7, 1.0, wood)
			KC.seg(c, bone, g - dir * 0.1, g - dir * 0.02, [[0.0, 0.03], [1.0, 0.024]], 6, 1.0, Color("2a2a2e"), {"paint": 0.0})
			for k in 4:
				var a := k * TAU / 4.0
				var side := (dir.cross(Vector3.RIGHT).normalized() * cos(a) + Vector3.RIGHT * sin(a))
				var p := g + dir * (0.5 + 0.035 * k)
				KC.seg(c, bone, p + side * 0.035, p + side * 0.085, [[0.0, 0.007], [1.0, 0.001]], 4, 1.0, Color("c9ccd2"), KC.FLAT)
		"pipe":
			var rust := Color("7a4a2a")
			var dir := Vector3(0, 0.55, 0.84).normalized()
			KC.sweep(c, bone, [g - dir * 0.09, g + dir * 0.42, g + dir * 0.5 + Vector3(0, 0.08, 0)], 0.022, 6, rust)
			KC.seg(c, bone, g + dir * 0.36, g + dir * 0.43, [[0.0, 0.033], [1.0, 0.033]], 6, 1.0, rust.darkened(0.25))
		"knife":
			var dir := Vector3(0, 0.12, 0.99).normalized()
			KC.seg(c, bone, g - dir * 0.06, g + dir * 0.05, [[0.0, 0.018], [1.0, 0.016]], 5, 0.8, Color("2a2a2e"), {"paint": 0.0})
			KC.seg(c, bone, g + dir * 0.05, g + dir * 0.07, [[0.0, 0.03], [1.0, 0.03]], 4, 0.4, Color("8d9197"), {"paint": 0.0})
			KC.seg(c, bone, g + dir * 0.07, g + dir * 0.29, [[0.0, 0.022, 1.0], [0.7, 0.018, 1.1], [1.0, 0.002, 1.2]], 4, 0.22, Color("d2d6dc"), {"paint": 0.0})
		"stones":
			stone(c, bone, g + Vector3(0, -0.01, 0.02), 0.052)
		"bottle":
			var glass := Color("3f6a3a")
			var dir := Vector3(0, -1, 0)
			KC.seg(c, bone, g - dir * 0.07, g + dir * 0.2, [[0.0, 0.016, 1.1], [0.3, 0.018, 1.05], [0.42, 0.038, 1.0], [0.95, 0.038, 0.9], [1.0, 0.03, 0.8]], 7, 1.0, glass)


## Un objeto de mano o arma suelto, como se ve en la mano (pose de agarre), para
## la biblioteca (prop-hand-objects-01, prop-rat-weapons-01). Misma geometría que
## `_shape`; "thrown_stone" es el proyectil de las ratas. Pivote al centro de la
## base, frente hacia +Z.
static func standalone(kind: String, d := {}) -> Node3D:
	var c := KC.ctx({})
	if kind == "thrown_stone":
		stone(c, "", Vector3.ZERO, 0.075)
	else:
		# Agarre a la altura real de la mano (el bastón y la carabina llegan al suelo).
		_shape(c, "", kind, d, Vector3(0, 0.8, 0), -1.0)
	var mi := KC.static_mesh(c.parts, "Mesh")
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var box := mi.get_aabb()
	mi.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	root.add_child(mi)
	return root


## Piedra facetada (también la usa el proyectil que lanzan las ratas).
static func stone(c: Dictionary, bone: String, p: Vector3, radius: float) -> void:
	KC.loft(c, bone, [KC.r(p + Vector3(0, -radius * 0.8, 0), radius * 0.5, radius * 0.5, radius * 0.5, 0.8), KC.r(p, radius, radius * 0.9, radius * 0.85, 1.0),
			KC.r(p + Vector3(0, radius * 0.75, 0), radius * 0.55, radius * 0.5, radius * 0.5, 1.1)], 6, Color("8a8a86"), {"jag": 0.12, "seed": 3})


static func _extra(c: Dictionary, d: Dictionary) -> void:
	var front := 0.142 + float(c.spec.top.loose) + float(c.spec.build.belly)
	var silver := Color("c9ccd2")
	match String(d.type):
		"backpack":
			var bag := KC.col(d.get("color"), Color("2c3a55"))
			KC.box(c, "Chest", Vector3(0, 1.26, -0.23), Vector3(0.3, 0.36, 0.16), bag, {"e": 3.5, "segments": 8})
			KC.box(c, "Chest", Vector3(0, 1.17, -0.32), Vector3(0.22, 0.14, 0.06), bag.darkened(0.15), {"e": 3.5, "segments": 8})
			for sd in [1.0, -1.0]:
				KC.sweep(c, "Chest", [Vector3(0.13 * sd, 1.14, front - 0.02), Vector3(0.14 * sd, 1.36, front), Vector3(0.14 * sd, 1.47, 0.03), Vector3(0.13 * sd, 1.42, -0.16)],
						0.017, 4, bag.darkened(0.3), {"paint": 0.0})
		"messenger":
			var bag := KC.col(d.get("color"), Color("7a4a2a"))
			KC.sweep(c, "Chest", [Vector3(0.23, 0.98, 0.06), Vector3(0.12, 1.2, front + 0.004), Vector3(-0.09, 1.42, front - 0.02), Vector3(-0.15, 1.47, 0.0),
					Vector3(-0.1, 1.4, -0.15), Vector3(0.14, 1.1, -0.15), Vector3(0.23, 0.98, -0.04)], 0.014, 4, bag.darkened(0.2), {"paint": 0.0})
			KC.box(c, "Hips", Vector3(0.255, 0.86, 0.02), Vector3(0.09, 0.22, 0.26), bag, {"e": 3.5, "segments": 8})
			KC.box(c, "Hips", Vector3(0.262, 0.93, 0.02), Vector3(0.095, 0.1, 0.265), bag.darkened(0.12), {"e": 3.5, "segments": 8})
		"lanyard":
			var lan := KC.col(d.get("color"), Color("7a2a30"))
			for sd in [1.0, -1.0]:
				KC.seg(c, "Chest", Vector3(0.06 * sd, 1.47, front - 0.05), Vector3(0.0, 1.22, front + 0.012), [[0.0, 0.007], [1.0, 0.007]], 4, 1.0, lan, KC.FLAT)
			KC.box(c, "Chest", Vector3(0, 1.18, front + 0.014), Vector3(0.055, 0.075, 0.01), Color("f2efe6"))
		"chain":
			KC.sweep(c, "Chest", [Vector3(-0.08, 1.47, front - 0.05), Vector3(-0.05, 1.37, front + 0.006), Vector3(0.0, 1.33, front + 0.01),
					Vector3(0.05, 1.37, front + 0.006), Vector3(0.08, 1.47, front - 0.05)], 0.006, 4, silver, KC.FLAT)
		"choker":
			KC.loft(c, "Neck", [KC.r(Vector3(0, 1.535, 0.006), 0.063, 0.062, 0.062, 1.0), KC.r(Vector3(0, 1.56, 0.008), 0.062, 0.061, 0.061, 1.0)], 8,
					KC.col(d.get("color"), Color("17161a")))
		"watch":
			KC.loft(c, "LeftLowerArm", [KC.r(Vector3(0.284, 0.9, 0), 0.07, 0.07, 0.07, 1.0), KC.r(Vector3(0.284, 0.925, 0), 0.07, 0.07, 0.07, 1.0)], 8, silver)
			KC.disc(c, "LeftLowerArm", Vector3(0.284, 0.912, 0.071), Vector3(0, 0, 1), 0.022, 1.0, Color("f2efe6"), 6, 0.008)
		"studs":
			for sd in [1.0, -1.0]:
				var lo := ("Left" if sd > 0 else "Right") + "LowerArm"
				KC.loft(c, lo, [KC.r(Vector3(0.283 * sd, 0.9, 0), 0.072, 0.072, 0.072, 0.9), KC.r(Vector3(0.283 * sd, 0.95, 0), 0.074, 0.074, 0.074, 1.0)], 8, Color("19181a"))
				for k in 4:
					var a := k * TAU / 4.0 + 0.4
					var p := Vector3(0.283 * sd + cos(a) * 0.074, 0.925, sin(a) * 0.074)
					KC.seg(c, lo, p, p + Vector3(cos(a), 0, sin(a)) * 0.03, [[0.0, 0.011], [1.0, 0.001]], 4, 1.0, silver, KC.FLAT)
		"sash":
			_sash(c, d)
		"pearls":
			var pearl := KC.col(d.get("color"), Color("ece6da"))
			for k in 11:
				var a := lerpf(0.15, PI - 0.15, k / 10.0)
				var p := Vector3(cos(a) * 0.1, 1.45 - sin(a) * 0.075, front - 0.045 + sin(a) * 0.05)
				KC.loft(c, "Chest", [KC.r(p + Vector3(0, -0.013, 0), 0.008, 0.008, 0.008, 0.8), KC.r(p, 0.015, 0.015, 0.015, 1.0),
						KC.r(p + Vector3(0, 0.013, 0), 0.008, 0.008, 0.008, 1.15)], 6, pearl, {"paint": 0.0})
		"tattoo":
			KC.loft(c, "RightLowerArm", [KC.r(Vector3(-0.276, 0.99, 0), 0.068, 0.068, 0.068, 1.0), KC.r(Vector3(-0.274, 1.04, 0), 0.07, 0.07, 0.07, 1.0)],
					8, KC.col(d.get("color"), Color("2a2a30")), {"paint": 0.0, "top_light": 0.0})
		"wallet_chain":
			# Cadena de billetera: de la presilla delantera al bolsillo de atrás,
			# colgando en curva por el costado del muslo izquierdo.
			var pts := []
			var bones := []
			var wide: float = 1.14 if String(c.spec.bottom.get("fit", "")) == "wide" else 1.0
			for k in 9:
				var u := k / 8.0
				var sag := sin(u * PI)
				var a := lerpf(0.55, -0.75, u)
				var rad := (0.135 + 0.025 * sag) * wide + 0.02
				pts.append(Vector3(0.1 + cos(a) * rad, 0.97 - 0.2 * sag, sin(a) * rad))
				bones.append(["Hips", "LeftUpperLeg", 0.6 * sag])
			KC.sweep(c, "Hips", pts, 0.0065, 4, KC.col(d.get("color"), silver), {"paint": 0.0}, bones)
		"belt":
			# Cinturón por fuera de la prenda (guerrera de uniforme) con hebilla al frente.
			var leather := KC.col(d.get("color"), Color("17161a"))
			var by: float = d.get("y", 1.0)
			var t: Array = c.torso_at.call(by)
			var hp: float = c.spec.build.hips
			t = [maxf(float(t[0]), 0.2 * hp) + 0.014, maxf(float(t[1]), 0.14) + 0.014, maxf(float(t[2]), 0.135) + 0.014]
			KC.loft(c, "Hips" if by < 1.04 else "Spine", [KC.r(Vector3(0, by - 0.03, 0.004), t[0], t[1], t[2], 0.9),
					KC.r(Vector3(0, by + 0.03, 0.004), t[0], t[1], t[2], 1.05)], 9, leather)
			KC.box(c, "Hips" if by < 1.04 else "Spine", Vector3(0, by, 0.004 + float(t[1]) + 0.004), Vector3(0.07, 0.06, 0.012),
					KC.col(d.get("buckle"), Color("c9a640")), {"paint": 0.0})
		"ring_belt":
			# Cinturón con una argolla grande al frente y una correa que cuelga
			# por el muslo y se mueve (hueso dinámico).
			var leather := KC.col(d.get("color"), Color("17161a"))
			var by: float = d.get("y", 0.98)
			# Por fuera del torso y de la pretina de la falda o pantalón (pelvis ≈ 0,2 × caderas).
			var t: Array = c.torso_at.call(by)
			var hp: float = c.spec.build.hips
			t = [maxf(float(t[0]), 0.2 * hp) + 0.016, maxf(float(t[1]), 0.14) + 0.016, maxf(float(t[2]), 0.135) + 0.016]
			KC.loft(c, "Hips", [KC.r(Vector3(0, by - 0.024, 0.004), t[0], t[1], t[2], 0.9),
					KC.r(Vector3(0, by + 0.024, 0.004), t[0], t[1], t[2], 1.05)], 12, leather)
			var rc := Vector3(-0.02, by - 0.02, 0.004 + float(t[1]) + 0.01)
			var ring := []
			for k in 13:
				var a := TAU * k / 12.0
				ring.append(rc + Vector3(cos(a) * 0.06, sin(a) * 0.06, 0))
			KC.sweep(c, "Hips", ring, 0.007, 5, silver, {"paint": 0.0})
			var top_p := rc + Vector3(-0.05, -0.02, 0.004)
			var tip := Vector3(-0.13, 0.6, 0.15)
			var strap := KC.dyn(c, "strap", "Hips", top_p, tip, {"stiffness": 14.0, "damping": 0.12, "gravity": 9.0, "limit": 0.7})
			KC.seg(c, strap, top_p, tip, [[0.0, 0.024], [0.97, 0.022], [1.0, 0.01]], 4, 0.25, leather, {"paint": 0.0})
			KC.box(c, strap, top_p + Vector3(-0.004, -0.04, 0.006), Vector3(0.05, 0.03, 0.008), silver, {"paint": 0.0})


## Banda terciada (presidencial): del hombro izquierdo a la cadera derecha, por
## delante y por la espalda, en franjas paralelas. Sigue la sección del torso y
## mezcla pesos por altura como el torso, así dobla con el cuerpo sin cortarse.
static func _sash(c: Dictionary, d: Dictionary) -> void:
	var colors: Array = d.get("colors", ["#2a4a9a", "#f2efe6", "#c0262e"])
	var n := 28
	var wide := 0.046
	for k in colors.size():
		var dy := (float(colors.size() - 1) * 0.5 - k) * wide
		var pts := []
		var bones := []
		for i in n + 1:
			var th := TAU * i / n
			var y := 1.21 + 0.25 * cos(th) + dy
			var sec: Array = c.torso_at.call(minf(y, 1.4))
			var fwd := sin(th)
			var z := 0.004 + fwd * (float(sec[1]) if fwd > 0.0 else float(sec[2]))
			pts.append(Vector3(cos(th) * float(sec[0]), y, z) + Vector3(cos(th), 0, fwd).normalized() * 0.008)
			bones.append("Hips" if y < 1.0 else (["Hips", "Spine", 0.5] if y < 1.08 else ("Spine" if y < 1.18 else (["Spine", "Chest", 0.5] if y < 1.26 else "Chest"))))
		KC.sweep(c, "Spine", pts, 0.024, 4, KC.col(colors[k]), {"paint": 0.0}, bones)
