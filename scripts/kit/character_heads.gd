extends RefCounted
## Cabezas, caras, pelo y manos por especie para character_kit.gd.
## Las tres especies comparten cuello, escala y el mismo sistema de rasgos
## (placas planas pegadas a la cara), y se diferencian por la forma del cráneo:
##   human: redonda con mentón · frog: ancha con ojos en domos · rat: hocico largo.
##
## Ficha `head` (claves opcionales):
##   comunes: scale, lid (0 abierto … 0.7 casi cerrado), brow (grados; + = ceño),
##            mouth, glasses (rect|round|cateye|thick|sun), glasses_color, earrings, piercings,
##            hair {style (none|messy|bob|bun|long|spiky|shaggy|quiff|flow|afro|slick|side),
##            color, streak, low (altura de los costados), open (apertura al frente),
##            temples (color de las patillas: canas)},
##            hat {style (kepi|peaked), color, band, visor, badge, strap} (gorra con visera, sobre el pelo)
##   human:   eyes (color), iris (escala), age (0–1: arrugas), liner, blush, nose (true/false o tamaño),
##            beard {style (full|mustache|stubble), color}
##   frog:    eyes, pupil (wide|round), cute, lashes, spots
##   rat:     eyes, glow, ears (escala), teeth, whiskers, cap (color de boina), tail

const KC := preload("res://scripts/kit/kit_common.gd")
const BP := preload("res://scripts/character/body_parts.gd")

## Cráneos: [y, z centro, semiancho, frente, atrás].
const HUMAN := [[1.52, 0.05, 0.05, 0.05, 0.045], [1.57, 0.035, 0.13, 0.12, 0.1], [1.64, 0.02, 0.195, 0.175, 0.165],
	[1.72, 0.01, 0.24, 0.215, 0.21], [1.82, 0.0, 0.258, 0.228, 0.238], [1.92, 0.0, 0.256, 0.222, 0.242],
	[2.0, -0.01, 0.228, 0.192, 0.218], [2.06, -0.02, 0.165, 0.135, 0.16], [2.1, -0.03, 0.06, 0.05, 0.06]]
const FROG := [[1.5, 0.04, 0.1, 0.1, 0.09], [1.56, 0.05, 0.25, 0.24, 0.17], [1.63, 0.05, 0.33, 0.3, 0.22],
	[1.7, 0.045, 0.352, 0.31, 0.24], [1.78, 0.03, 0.335, 0.29, 0.24], [1.86, 0.02, 0.285, 0.245, 0.22],
	[1.93, 0.0, 0.2, 0.165, 0.17], [1.97, -0.01, 0.07, 0.06, 0.07]]
const RAT := [[1.52, 0.02, 0.08, 0.08, 0.08], [1.58, 0.02, 0.165, 0.15, 0.155], [1.68, 0.01, 0.212, 0.19, 0.2],
	[1.78, 0.0, 0.222, 0.2, 0.214], [1.88, -0.01, 0.19, 0.165, 0.19], [1.95, -0.02, 0.1, 0.08, 0.1], [1.975, -0.02, 0.03, 0.03, 0.03]]

const HEAD_DEFAULTS := {
	"human": {"scale": 1.22, "eyes": "#3a2418", "iris": 1.0, "age": 0.0, "lid": 0.3, "brow": -6.0, "mouth": "smirk", "nose": true, "liner": false,
		"blush": "", "beard": {"style": "", "color": ""}, "glasses": "", "glasses_color": "#1d1d20", "earrings": false, "piercings": false,
		"hair": {"style": "messy", "color": "#2b1d14", "streak": ""}},
	"frog": {"scale": 1.12, "eyes": "#d9a630", "lid": 0.2, "brow": 0.0, "mouth": "smile", "pupil": "wide", "cute": false,
		"lashes": false, "spots": "", "glasses": "", "glasses_color": "#1d1d20", "earrings": false, "piercings": false,
		"hair": {"style": "none", "color": "#5a3a24", "streak": ""}},
	"rat": {"scale": 1.2, "eyes": "#ff2a1e", "glow": 2.6, "lid": 0.0, "brow": 24.0, "mouth": "teeth", "ears": 1.0,
		"whiskers": true, "cap": "", "tail": true, "glasses": "", "glasses_color": "#1d1d20", "earrings": false,
		"piercings": false, "cigarette": false, "hair": {"style": "none", "color": "#141216", "streak": ""}},
}


static func build(c: Dictionary) -> void:
	var s: Dictionary = c.spec
	var sp: String = s.species
	var h: Dictionary = KC.merge(HEAD_DEFAULTS.get(sp, HEAD_DEFAULTS.human), s.head)
	c["h"] = h
	var table: Array = HUMAN
	if sp == "frog":
		table = FROG
	elif sp == "rat":
		table = RAT
	c["table"] = table
	var from: int = c.parts.size()
	var dyn_from: int = c.dyn.size()
	match sp:
		"frog":
			_frog(c, h)
		"rat":
			_rat(c, h)
		_:
			_human(c, h)
	_hair(c, h, table)
	_hat(c, h, table)
	_glasses(c, h)
	_lids(c, h, sp, table)
	var k: float = h.scale
	if not is_equal_approx(k, 1.0):
		BP.scale_parts(c.parts, from, Vector3(0, 1.5, 0), k)
	# Ranas y ratas casi no tienen cuello: la cabeza baja sobre los hombros.
	var drop: float = {"frog": 0.05, "rat": 0.025}.get(sp, 0.0)
	for i in range(from, c.parts.size()):
		c.parts[i].xform.origin.y -= drop
	# Los huesos dinámicos de la cabeza siguen la misma escala y bajada.
	for i in range(dyn_from, c.dyn.size()):
		for key in ["origin", "tip"]:
			c.dyn[i][key] = Vector3(0, 1.5, 0) + ((c.dyn[i][key] as Vector3) - Vector3(0, 1.5, 0)) * k - Vector3(0, drop, 0)
	var top: float = table[table.size() - 1][0]
	var wmax := 0.0
	var fmax := 0.0
	var bmax := 0.0
	for row in table:
		wmax = maxf(wmax, row[2])
		fmax = maxf(fmax, row[3])
		bmax = maxf(bmax, row[4])
	c["head"] = {"cy": 1.5 + (1.8 - 1.5) * k - drop, "w": wmax * k, "top": 1.5 + (top - 1.5) * k - drop, "front": fmax * k, "back": bmax * k}


## Frente del cráneo en (x, y): interpola los anillos elípticos de la tabla.
static func fz(table: Array, x: float, y: float, lift := 0.0) -> float:
	for i in table.size() - 1:
		var a: Array = table[i]
		var b: Array = table[i + 1]
		if y >= a[0] and y <= b[0]:
			var t: float = (y - float(a[0])) / (float(b[0]) - float(a[0]))
			var w: float = lerpf(a[2], b[2], t)
			return lerpf(a[1], b[1], t) + lerpf(a[3], b[3], t) * sqrt(maxf(1.0 - (x / w) * (x / w), 0.0)) + lift
	return lift


static func _skull(c: Dictionary, table: Array, color: Color, segments := 10, lower: Color = Color(0, 0, 0, 0), lower_y := 0.0) -> void:
	var rings := []
	for row in table:
		var colr: Color = lower if (lower.a > 0.0 and row[0] < lower_y) else color
		var shade := 0.8 if row[0] < 1.6 else 1.0
		rings.append(KC.rc(Vector3(0, row[0], row[1]), row[2], row[3], row[4], colr, shade))
	KC.loft(c, "Head", rings, segments, null, {"top_light": 0.14, "under_dark": 0.4, "paint": 0.02})


## Placa plana pegada a la cara: óvalo (w, u arriba, d abajo) centrado en `p`,
## girado `yaw` (hacia afuera) y `roll` (inclinación). Ojos, párpados, brillos.
static func plate(c: Dictionary, p: Vector3, yaw: float, roll: float, w: float, u: float, d: float, color: Color,
		thick := 0.012, segments := 10, material: Material = null) -> void:
	var rings := [KC.r(Vector3.ZERO, w, u, d), KC.r(Vector3(0, 0, thick), w * 0.96, u * 0.96, d * 0.96)]
	var o := KC.FLAT.merged({"axis": "z"})
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3(0, 0, 1), deg_to_rad(roll)), p)
	KC.add(c, KC.MK.facet(rings, segments, KC.tones(color), o), "Head", [], xf, material)


## Trazo por una polilínea sobre la cara (boca, cejas finas).
static func stroke(c: Dictionary, pts: Array, radius: float, color: Color) -> void:
	for i in pts.size() - 1:
		KC.seg(c, "Head", pts[i], pts[i + 1], [[-0.12, radius], [1.12, radius]], 4, 0.8, color, KC.FLAT)


# --- Humano --------------------------------------------------------------------

static func _human(c: Dictionary, h: Dictionary) -> void:
	var skin: Color = c.skin
	var t := HUMAN
	_skull(c, t, skin)
	var hair_col := KC.col(h.hair.color)
	var dark := hair_col.darkened(0.35)
	var ey := 1.79
	for sd in [1.0, -1.0]:
		var ex: float = 0.1 * sd
		var p := Vector3(ex, ey, fz(t, ex, ey, -0.004))
		var yaw: float = 20.0 * sd
		var lid: float = h.lid
		var up := 0.056 * (1.0 - lid * 0.85)
		plate(c, p, yaw, 0, 0.05, up, 0.058, Color("f2eee6"))
		var fwd := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, 1)
		var ir: float = h.iris
		plate(c, p + fwd * 0.008 + Vector3(-0.004 * sd, -0.004, 0), yaw, 0, 0.034 * ir, minf(0.04 * ir, up - 0.004), 0.044 * ir, KC.col(h.eyes), 0.012, 8)
		plate(c, p + fwd * 0.02 + Vector3(-0.012 * ir, (0.012 if up > 0.03 else 0.0) * ir, 0), yaw, 0, 0.009 * ir, 0.009 * ir, 0.009 * ir, Color.WHITE, 0.006, 6)
		# Pestaña superior (línea del párpado) y delineado opcional.
		var lr := 0.011 if h.liner else 0.007
		var a := p + fwd * 0.014 + Vector3(-0.056 * sd, up * 0.75, 0)
		var b := p + fwd * 0.006 + Vector3(0.06 * sd, up * 0.7 - 0.008, -0.012)
		KC.seg(c, "Head", a, a.lerp(b, 0.5) + Vector3(0, up * 0.32, 0.004), [[-0.1, lr], [1.1, lr]], 4, 0.8, dark, KC.FLAT)
		KC.seg(c, "Head", a.lerp(b, 0.5) + Vector3(0, up * 0.32, 0.004), b + (Vector3(0.016 * sd, 0.012, 0) if h.liner else Vector3.ZERO),
				[[-0.1, lr], [1.1, lr * 0.8]], 4, 0.8, dark, KC.FLAT)
		# Ceja gruesa: `brow` > 0 baja el extremo interior (ceño).
		var tilt: float = tan(deg_to_rad(float(h.brow))) * 0.11
		var bi := Vector3(0.04 * sd, 1.885 - tilt * 0.5, fz(t, 0.04, 1.885, 0.006))
		var bo := Vector3(0.158 * sd, 1.885 + tilt * 0.5 - 0.008, fz(t, 0.158, 1.885, 0.004))
		KC.seg(c, "Head", bi, bo, [[0.0, 0.019], [1.0, 0.012]], 5, 0.7, dark, KC.FLAT)
		# Oreja.
		KC.seg(c, "Head", Vector3(0.235 * sd, 1.78, -0.01), Vector3(0.285 * sd, 1.78, -0.03), [[0.0, 0.05, 1.0], [1.0, 0.04, 0.9]], 7, 1.35, skin,
				{"cap_shade": 0.85})
		if h.earrings:
			KC.sweep(c, "Head", _circle(Vector3(0.278 * sd, 1.715, -0.02), Vector3(1, 0, 0), 0.018, 6), 0.005, 4, Color("c9ccd2"), KC.FLAT)
		if String(h.blush) != "":
			plate(c, Vector3(0.15 * sd, 1.7, fz(t, 0.15, 1.7, -0.004)), 34.0 * sd, 0, 0.036, 0.02, 0.02, KC.col(h.blush), 0.008, 8)
	var nk: float = float(h.nose)
	if nk > 0.0:
		# Nariz en cuña; `nose` > 1 la agranda y la saca hacia adelante (caricatura).
		KC.seg(c, "Head", Vector3(0, 1.8, fz(t, 0, 1.8, -0.01)), Vector3(0, 1.72 - 0.02 * nk, fz(t, 0, 1.7, 0.035 * nk)),
				[[0.0, 0.012 * nk, 1.05], [0.75, 0.027 * nk, 1.1], [1.0, 0.018 * nk, 0.8]], 5, 0.85, skin, {"cap_shade": 0.8})
	if float(h.age) > 0.0:
		_age(c, h, t, skin)
	var lift := _beard(c, h, t, skin)
	_mouth(c, t, String(h.mouth), 1.64, 0.062, Color("6a3229"), lift)


## Marcas de edad (`age` 0–1): bolsas bajo los ojos, patas de gallo y surcos
## nasogenianos (desde 0,4 también patas de gallo). Trazos en un tono más oscuro
## de la piel, como el resto de los rasgos.
static func _age(c: Dictionary, h: Dictionary, t: Array, skin: Color) -> void:
	var a: float = clampf(float(h.age), 0.0, 1.0)
	var line := skin.darkened(0.18 + 0.14 * a)
	var rad := 0.0045 + 0.002 * a
	for sd in [1.0, -1.0]:
		# Surco de la nariz a la comisura.
		var pts := []
		for q in [[0.05, 1.715], [0.075, 1.68], [0.088, 1.645], [0.09, 1.615]]:
			pts.append(Vector3(float(q[0]) * sd, q[1], fz(t, q[0], q[1], 0.002)))
		stroke(c, pts, rad, line)
		# Bolsa bajo el ojo.
		var bag := []
		for q in [[0.06, 1.728], [0.1, 1.718], [0.14, 1.728]]:
			bag.append(Vector3(float(q[0]) * sd, q[1], fz(t, q[0], q[1], 0.002)))
		stroke(c, bag, rad * 0.9, line)
		if a >= 0.4:
			for k in 2:
				var p := Vector3(0.172 * sd, 1.8 - k * 0.026, fz(t, 0.172, 1.8 - k * 0.026, 0.0))
				stroke(c, [p, p + Vector3(0.03 * sd, 0.008 - k * 0.018, -0.022)], rad * 0.8, line)


## Barba y bigote (humano). Devuelve cuánto sobresale del mentón, para que la
## boca quede encima. full: barba cerrada con bigote; mustache: solo bigote;
## stubble: barba de puntos.
static func _beard(c: Dictionary, h: Dictionary, t: Array, skin: Color) -> float:
	var style := String(h.beard.style)
	if style == "":
		return 0.0
	var col := KC.col(h.beard.color, KC.col(h.hair.color))
	if style == "stubble":
		var k := 0
		for q in [[0.0, 1.55], [0.05, 1.56], [-0.05, 1.56], [0.1, 1.58], [-0.1, 1.58], [0.15, 1.62], [-0.15, 1.62], [0.18, 1.67],
				[-0.18, 1.67], [0.2, 1.72], [-0.2, 1.72], [0.03, 1.6], [-0.035, 1.6], [0.08, 1.61], [-0.08, 1.615], [0.13, 1.66],
				[-0.13, 1.665], [0.045, 1.675], [-0.045, 1.675], [0.0, 1.68], [0.16, 1.7], [-0.16, 1.71]]:
			var p := Vector3(q[0], q[1], fz(t, q[0], q[1], -0.002))
			KC.disc(c, "Head", p, Vector3(float(q[0]) * 2.5, -0.3, 1.0), 0.0085 + 0.002 * (k % 2), 1.0, col, 5, 0.008)
			k += 1
		return 0.0
	var hair := {"jag": 0.035, "seed": 17, "cap_shade": 0.5}
	if style == "full":
		# Cubre mentón y mejillas, abierta atrás; arriba se esconde en la piel del
		# frente y sigue por los costados hasta las patillas.
		var back := func(o: float) -> Vector2:
			return Vector2(-PI * 0.5 + o, -PI * 0.5 - o + TAU)
		var rows := [[1.47, 0.075, 0.07, 0.07, 0.05, 1.4, 0.8], [1.53, 0.05, 0.145, 0.15, 0.1, 1.2, 0.95], [1.6, 0.03, 0.205, 0.198, 0.15, 1.0, 1.0],
				[1.68, 0.015, 0.25, 0.225, 0.19, 0.85, 1.05], [1.76, 0.008, 0.262, 0.17, 0.2, 0.8, 1.05], [1.82, 0.0, 0.264, 0.15, 0.2, 0.9, 1.0]]
		var rings := []
		for q in rows:
			rings.append(KC.r(Vector3(0, q[0], q[1]), q[2], q[3], q[4], q[6], {"arc": back.call(q[5])}))
		KC.loft(c, "Head", rings, 12, col, hair.merged({"arc": back.call(1.0), "thickness": 0.02, "inner_shade": 0.3}, true))
	# Bigote: dos mechones gruesos sobre la boca.
	var my := 1.672
	for sd in [1.0, -1.0]:
		KC.seg(c, "Head", Vector3(0.004 * sd, my + 0.012, fz(t, 0.0, my, 0.022 if style == "full" else 0.008)),
				Vector3(0.085 * sd, my - 0.022, fz(t, 0.085, my - 0.02, 0.012 if style == "full" else 0.004)),
				[[0.0, 0.024, 0.8], [0.6, 0.022, 1.0], [1.0, 0.008, 1.05]], 5, 0.5, col, hair)
	return 0.028 if style == "full" else 0.0


static func _mouth(c: Dictionary, t: Array, kind: String, y: float, half: float, color: Color, lift := 0.0) -> void:
	var shapes := {"smirk": [[-1.0, 0.004], [-0.3, -0.006], [0.45, 0.0], [1.0, 0.024]], "smile": [[-1.0, 0.018], [-0.4, -0.004], [0.4, -0.004], [1.0, 0.018]],
			"flat": [[-1.0, 0.0], [1.0, 0.0]], "frown": [[-1.0, -0.016], [-0.3, 0.002], [0.3, 0.002], [1.0, -0.016]],
			"grin": [[-1.0, 0.026], [-0.5, -0.004], [0.5, -0.004], [1.0, 0.026]]}
	var pts := []
	for q in shapes.get(kind, shapes.flat):
		var x: float = float(q[0]) * half
		pts.append(Vector3(x, y + float(q[1]), fz(t, x, y, 0.004 + lift)))
	stroke(c, pts, 0.0085, color)


# --- Rana ----------------------------------------------------------------------

static func _frog(c: Dictionary, h: Dictionary) -> void:
	var skin: Color = c.skin
	var t := FROG
	_skull(c, t, skin, 12, c.skin2, 1.66)
	var dark := skin.darkened(0.7)
	var cute: bool = h.cute
	for sd in [1.0, -1.0]:
		var ec := Vector3(0.17 * sd, 1.945, 0.075)
		# Domo del ojo.
		var dome := []
		for q in [[-0.1, 0.05], [-0.05, 0.102], [0.0, 0.118], [0.06, 0.1], [0.105, 0.04]]:
			dome.append(KC.r(ec + Vector3(0, q[0], 0), q[1], q[1], q[1]))
		KC.loft(c, "Head", dome, 8, skin, {"top_light": 0.14})
		var yaw: float = 16.0 * sd
		var fwd := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, 1)
		var p := ec + fwd * 0.094 + Vector3(0, 0.004, 0)
		var lid: float = h.lid
		var er := 0.088 if cute else 0.082
		var up := er * (1.0 - lid * 0.95)
		plate(c, p, yaw, 0, er, up, er, KC.col(h.eyes), 0.014, 10)
		var round_pupil: bool = cute or String(h.pupil) == "round"
		var pw := er * (0.66 if round_pupil else 0.6)
		var ph := er * (0.7 if round_pupil else 0.34)
		plate(c, p + fwd * 0.01 + Vector3(0, -0.006, 0), yaw, 0, pw, minf(ph, up - 0.006), ph, Color("111013"), 0.012, 8)
		if round_pupil:
			plate(c, p + fwd * 0.024 + Vector3(-0.02, 0.022 if up > er * 0.6 else 0.0, 0), yaw, 0, 0.016, 0.016, 0.016, Color.WHITE, 0.006, 6)
		if lid > 0.25:
			KC.seg(c, "Head", p + fwd * 0.014 + Vector3(-er * sd, up - 0.006, -0.01), p + fwd * 0.014 + Vector3(er * sd, up - 0.006, -0.02),
					[[0.0, 0.01], [1.0, 0.01]], 4, 0.8, dark, KC.FLAT)
		if h.lashes:
			for k in 3:
				var la := p + fwd * 0.01 + Vector3((0.03 + k * 0.024) * sd, up * (0.9 - k * 0.12), 0)
				KC.seg(c, "Head", la, la + Vector3(0.022 * sd, 0.03 - k * 0.006, 0), [[0.0, 0.006], [1.0, 0.002]], 4, 1.0, Color("111013"), KC.FLAT)
		KC.disc(c, "Head", Vector3(0.036 * sd, 1.81, fz(t, 0.036, 1.81, 0.002)), Vector3(0, 0.2, 1), 0.009, 1.0, dark, 5, 0.006)
		if h.earrings:
			KC.sweep(c, "Head", _circle(Vector3(0.34 * sd, 1.66, 0.02), Vector3(0, 0, 1), 0.03, 8), 0.006, 4, Color("c9ccd2"), KC.FLAT)
	# Boca ancha que recorre el frente de la cabeza.
	var kind := String(h.mouth)
	var pts := []
	var n := 10
	for i in n + 1:
		var u := float(i) / n * 2.0 - 1.0
		var x := u * 0.285
		var lift := 0.0
		if kind in ["smile", "open"]:
			lift = 0.034 * pow(absf(u), 2.5)
		elif kind == "frown":
			lift = -0.03 * pow(absf(u), 2.0)
		elif kind == "smirk":
			lift = 0.04 * pow(maxf(u, 0.0), 2.0)
		pts.append(Vector3(x, 1.685 + lift, fz(t, x, 1.685 + lift, 0.003)))
	KC.sweep(c, "Head", pts, 0.0085, 4, dark, KC.FLAT)
	if kind == "open":
		plate(c, Vector3(0, 1.662, fz(t, 0, 1.662, -0.004)), 0, 0, 0.1, 0.004, 0.036, Color("7a2a2a"), 0.008, 8)
	if String(h.spots) != "":
		var sc := KC.col(h.spots)
		for k in 6:
			var a := k * 1.05 + 0.3
			var py := 1.84 + 0.05 * sin(k * 2.3)
			var px := cos(a) * 0.22
			var pzs := -absf(sin(a)) * 0.16
			KC.disc(c, "Head", Vector3(px, py, pzs - 0.02), Vector3(px, 0.4, pzs - 0.05), 0.022 + 0.01 * (k % 2), 1.0, sc, 5, 0.03)


# --- Rata ----------------------------------------------------------------------

static func _rat(c: Dictionary, h: Dictionary) -> void:
	var fur: Color = c.skin
	var fur2: Color = c.skin2
	var pink := Color("d79c9a")
	var t := RAT
	_skull(c, t, fur)
	# Hocico largo, más claro por abajo.
	KC.loft(c, "Head", [KC.r(Vector3(0, 1.69, 0.1), 0.135, 0.1, 0.1, 0.95), KC.r(Vector3(0, 1.678, 0.27), 0.095, 0.075, 0.07, 1.0),
			KC.r(Vector3(0, 1.664, 0.41), 0.056, 0.05, 0.045, 1.05), KC.r(Vector3(0, 1.658, 0.47), 0.03, 0.03, 0.028, 1.0)], 8, fur,
			{"axis": "z", "under_dark": 0.0, "top_light": 0.2})
	KC.loft(c, "Head", [KC.r(Vector3(0, 1.635, 0.12), 0.1, 0.03, 0.05, 1.0), KC.r(Vector3(0, 1.63, 0.3), 0.07, 0.025, 0.035, 1.0),
			KC.r(Vector3(0, 1.63, 0.42), 0.036, 0.02, 0.022, 1.0)], 6, fur2, {"axis": "z", "under_dark": 0.2})
	KC.seg(c, "Head", Vector3(0, 1.668, 0.455), Vector3(0, 1.668, 0.51), [[0.0, 0.028], [0.55, 0.034], [1.0, 0.014]], 6, 0.85, pink)
	for sd in [1.0, -1.0]:
		KC.box(c, "Head", Vector3(0.014 * sd, 1.592, 0.425), Vector3(0.024, 0.05, 0.014), Color("efe8d6"), {"paint": 0.0})
		if h.whiskers:
			for k in 3:
				KC.seg(c, "Head", Vector3(0.045 * sd, 1.655, 0.39), Vector3(0.22 * sd, 1.63 + k * 0.035, 0.36 - k * 0.02),
						[[0.0, 0.004], [1.0, 0.0015]], 3, 1.0, Color("e6dfd0"), KC.FLAT)
		# Mechones de la mejilla.
		for k in 3:
			var a := Vector3(0.17 * sd, 1.69 - k * 0.045, 0.02 - k * 0.02)
			KC.seg(c, "Head", a, a + Vector3(0.13 * sd, -0.03 - k * 0.02, -0.07), [[0.0, 0.05, 0.9], [0.5, 0.04, 1.05], [1.0, 0.004, 1.1]], 4, 0.5, fur)
		# Orejas grandes con interior rosado.
		var es: float = h.ears
		var ep := Vector3(0.175 * sd, 1.98, -0.04)
		var en := Vector3(0.28 * sd, 0.0, 1.0).normalized()
		KC.seg(c, "Head", ep - en * 0.012, ep + en * 0.012, [[0.0, 0.132 * es, 0.9], [1.0, 0.126 * es, 1.0]], 8, 1.12, fur, {"cap_shade": 0.9})
		KC.disc(c, "Head", ep + en * 0.016 + Vector3(0, -0.008, 0), en, 0.092 * es, 1.12, pink, 8, 0.008)
		if h.piercings:
			for k in 2:
				KC.sweep(c, "Head", _circle(ep + Vector3((0.11 + k * 0.012) * sd * es, 0.03 + k * 0.06, 0.01), Vector3(0, 0, 1), 0.018, 6), 0.005, 4,
						Color("c9ccd2"), KC.FLAT)
		# Ojos rasgados que brillan y ceño.
		var ex: float = 0.092 * sd
		var p := Vector3(ex, 1.765, fz(t, ex, 1.765, -0.002))
		plate(c, p, 22.0 * sd, 14.0 * sd, 0.04, 0.02, 0.024, KC.col(h.eyes), 0.012, 8, KC.emissive(KC.col(h.eyes), float(h.glow)))
		var tilt: float = tan(deg_to_rad(float(h.brow))) * 0.1
		KC.seg(c, "Head", Vector3(0.03 * sd, 1.8 - tilt * 0.5, fz(t, 0.03, 1.8, 0.012)), Vector3(0.155 * sd, 1.8 + tilt * 0.5, fz(t, 0.155, 1.8, 0.004)),
				[[0.0, 0.02], [1.0, 0.012]], 5, 0.7, fur.darkened(0.55), KC.FLAT)
	if String(h.mouth) in ["grin", "snarl"]:
		for sd in [1.0, -1.0]:
			stroke(c, [Vector3(0.02 * sd, 1.625, 0.43), Vector3(0.07 * sd, 1.622, 0.3), Vector3(0.115 * sd, 1.64, 0.16)], 0.006, fur.darkened(0.7))
			if String(h.mouth) == "snarl":
				for k in 3:
					KC.box(c, "Head", Vector3((0.05 + k * 0.022) * sd, 1.612, 0.36 - k * 0.06), Vector3(0.012, 0.022, 0.012), Color("efe8d6"), {"paint": 0.0})
	if String(h.cap) != "":
		var cap := KC.col(h.cap)
		KC.loft(c, "Head", [KC.r(Vector3(0, 1.9, -0.01), 0.2, 0.19, 0.2, 0.8), KC.r(Vector3(0, 1.95, -0.01), 0.215, 0.21, 0.21, 1.0),
				KC.r(Vector3(0, 1.99, -0.02), 0.13, 0.12, 0.14, 1.1)], 8, cap)
		KC.loft(c, "Head", [KC.r(Vector3(0, 1.9, 0.17), 0.14, 0.012, 0.012, 0.9, {"e": 3.0}), KC.r(Vector3(0, 1.89, 0.27), 0.1, 0.01, 0.01, 1.0, {"e": 3.0})],
				6, cap.darkened(0.15), {"axis": "z"})
	if h.cigarette:
		KC.seg(c, "Head", Vector3(0.2, 1.9, 0.0), Vector3(0.2, 1.92, 0.13), [[0.0, 0.009], [1.0, 0.009]], 5, 1.0, Color("f0ece4"), KC.FLAT)


## Párpados cerrados para el pestañeo: placas del color de la piel sobre cada
## ojo, con la línea de las pestañas. Van en una malla aparte ("Lids", oculta)
## que scripts/character/face_blink.gd muestra un instante.
static func _lids(c: Dictionary, h: Dictionary, sp: String, t: Array) -> void:
	var from: int = c.parts.size()
	var skin: Color = c.skin
	for sd in [1.0, -1.0]:
		if sp == "frog":
			var er := 0.088 if h.cute else 0.082
			var fwd := Basis(Vector3.UP, deg_to_rad(16.0 * sd)) * Vector3(0, 0, 1)
			var p: Vector3 = Vector3(0.17 * sd, 1.949, 0.075) + fwd * 0.118
			plate(c, p, 16.0 * sd, 0, er * 1.06, er * 1.06, er * 1.06, skin.darkened(0.06), 0.012, 10)
			KC.seg(c, "Head", p + fwd * 0.014 + Vector3(-er * sd, -0.01, -0.012), p + fwd * 0.014 + Vector3(er * sd, -0.01, -0.02),
					[[0.0, 0.008], [1.0, 0.008]], 4, 0.8, skin.darkened(0.7), KC.FLAT)
		elif sp == "rat":
			var ex: float = 0.092 * sd
			var fwd := Basis(Vector3.UP, deg_to_rad(22.0 * sd)) * Vector3(0, 0, 1)
			plate(c, Vector3(ex, 1.765, fz(t, ex, 1.765, -0.002)) + fwd * 0.016, 22.0 * sd, 14.0 * sd, 0.046, 0.026, 0.03, skin.darkened(0.3), 0.01, 8)
		else:
			var ex: float = 0.1 * sd
			var fwd := Basis(Vector3.UP, deg_to_rad(20.0 * sd)) * Vector3(0, 0, 1)
			var p: Vector3 = Vector3(ex, 1.79, fz(t, ex, 1.79, -0.004)) + fwd * 0.026
			plate(c, p, 20.0 * sd, 0, 0.056, 0.062, 0.064, skin.darkened(0.05), 0.01, 10)
			KC.seg(c, "Head", p + fwd * 0.012 + Vector3(-0.052 * sd, -0.03, 0.0), p + fwd * 0.006 + Vector3(0.056 * sd, -0.034, -0.012),
					[[0.0, 0.008], [1.0, 0.007]], 4, 0.8, KC.col(h.hair.color).darkened(0.35), KC.FLAT)
	for i in range(from, c.parts.size()):
		c.parts[i]["layer"] = "lids"


## Cola de las ratas: cuelga de la cadera y se curva hacia arriba (no toca el
## suelo ni al agacharse). Va fuera de build() para no escalarse con la cabeza.
static func tail(c: Dictionary) -> void:
	if c.spec.species != "rat" or not c.h.get("tail", true):
		return
	var tp := [Vector3(0, 0.9, -0.12), Vector3(0.0, 0.74, -0.32), Vector3(0.03, 0.62, -0.5), Vector3(0.08, 0.56, -0.68),
			Vector3(0.15, 0.58, -0.86), Vector3(0.22, 0.68, -0.98)]
	KC.sweep(c, "Hips", tp, [0.04, 0.036, 0.03, 0.024, 0.017, 0.008], 6, Color("d79c9a"))


# --- Pelo, lentes, manos ---------------------------------------------------------

static func _circle(center: Vector3, normal: Vector3, radius: float, n: int) -> Array:
	var b := Basis.looking_at(normal.normalized(), Vector3.UP if absf(normal.normalized().y) < 0.95 else Vector3.FORWARD)
	var pts := []
	for i in n + 1:
		var a := TAU * i / n
		pts.append(center + b * Vector3(cos(a) * radius, sin(a) * radius, 0))
	return pts


static func _hair(c: Dictionary, h: Dictionary, t: Array) -> void:
	var style: String = h.hair.style
	if style == "none":
		return
	var col := KC.col(h.hair.color)
	if style == "afro":
		_afro(c, t, col)
		return
	var top_y: float = t[t.size() - 1][0]
	var line: float = top_y - 0.2 # altura de la línea del pelo sobre la frente
	var frog: bool = c.spec.species == "frog"
	if frog:
		line = top_y - 0.07 # los ojos van arriba: el pelo queda detrás de los domos
	# Casquete: copia agrandada de la parte alta del cráneo.
	var cap := []
	for row in t:
		if row[0] >= line - 0.001:
			cap.append(KC.r(Vector3(0, float(row[0]) + 0.012, row[1]), float(row[2]) * 1.06, float(row[3]) * 1.06, float(row[4]) * 1.08,
					0.8 if cap.is_empty() else 1.05))
	KC.loft(c, "Head", cap, 10, col, {"jag": 0.04 if style in ["messy", "spiky", "shaggy"] else 0.0, "cap_shade": 0.4, "seed": 5})
	# Costados y nuca: cortina abierta al frente.
	# Borde de la nuca: bajo, para que la cabeza no quede pelada atrás.
	var low := {"messy": 1.62, "spiky": 1.64, "shaggy": 1.6, "bob": 1.58, "bun": 1.64, "long": 1.42, "quiff": 1.64, "flow": 1.6,
			"slick": 1.62, "side": 1.6}
	var open := {"bob": 1.2, "long": 1.3, "flow": 1.25}
	var o: float = h.hair.get("open", open.get(style, 1.7))
	if frog:
		o = maxf(o, 1.75)
	var arc := Vector2(PI * 0.5 + o, PI * 0.5 - o + TAU)
	var lo: float = h.hair.get("low", low.get(style, 1.7))
	var sides := []
	# Un anillo por fila del cráneo (si no, el cráneo asoma por la cortina donde
	# es más ancho: rendijas de piel en sienes y nuca). El último se mete bajo el
	# casquete: sin rendija.
	var y_top := line + 0.08
	var ys := [lo]
	for row in t:
		if float(row[0]) > lo + 0.03 and float(row[0]) < y_top - 0.03:
			ys.append(float(row[0]))
	if ys.size() == 1:
		ys.append((lo + y_top) * 0.5)
	ys.append(y_top)
	var side_col := KC.col(h.hair.get("temples", ""), col)
	for y in ys:
		var yy := clampf(y, float(t[1][0]), top_y - 0.02)
		var w := 0.0
		var fr := 0.0
		var bk := 0.0
		for i in t.size() - 1:
			if yy >= t[i][0] and yy <= t[i + 1][0]:
				var q: float = (yy - float(t[i][0])) / (float(t[i + 1][0]) - float(t[i][0]))
				w = lerpf(t[i][2], t[i + 1][2], q)
				fr = lerpf(t[i][3], t[i + 1][3], q)
				bk = lerpf(t[i][4], t[i + 1][4], q)
		if y < float(t[1][0]):
			w = maxf(w, 0.2)
			bk = maxf(bk, 0.18)
		# Apertura: abajo deja libres cara y orejas; arriba se cierra hasta las
		# sienes para que los costados no queden pelados (humanos).
		var oy := o if frog else lerpf(o, minf(o, 1.0), sqrt(clampf((y - lo) / (y_top - lo), 0.0, 1.0)))
		sides.append(KC.r(Vector3(0, y, 0.0), w * 1.09, fr * 1.06, bk * 1.12, 0.75 if is_equal_approx(y, lo) else 1.0,
				{"arc": Vector2(PI * 0.5 + oy, PI * 0.5 - oy + TAU)}))
	KC.loft(c, "Head", sides, 12, col, {"arc": arc, "thickness": 0.035, "inner_shade": 0.3, "jag": 0.02 if style != "bob" else 0.0, "seed": 9})
	# Patillas delante de la oreja (pelo corto de humano).
	if not frog and style in ["messy", "spiky", "shaggy", "quiff", "slick", "side"]:
		for sd in [1.0, -1.0]:
			var x: float = 0.232 * sd
			KC.seg(c, "Head", Vector3(x, line + 0.05, fz(t, absf(x) - 0.012, line, -0.03)), Vector3(x * 1.02, 1.74, fz(t, absf(x) - 0.01, 1.74, -0.022)),
					[[0.0, 0.03, 0.8], [0.7, 0.026, 1.0], [1.0, 0.012, 0.9]], 5, 0.55, side_col, {"cap_shade": 0.5})
	# Mechones: [x, largo, inclinación] del flequillo; el resto según estilo.
	var locks := []
	var fr_y := line + 0.06
	var hooded: bool = c.spec.top.get("hood", "none") == "up"
	if style in ["messy", "spiky", "shaggy"]:
		for q in [[-0.17, 0.1, 0.05], [-0.1, 0.13, 0.03], [-0.03, 0.12, -0.03], [0.04, 0.14, 0.03], [0.11, 0.12, -0.02], [0.175, 0.1, -0.05]]:
			var x: float = q[0]
			locks.append([Vector3(x, fr_y + 0.03, fz(t, x, fr_y, 0.0)), Vector3(x + float(q[2]), fr_y - float(q[1]) * 0.75, fz(t, x, fr_y - 0.06, 0.03)), 0.05])
		for q in ([] if hooded else [[-0.12, 0.05, 0.1], [0.02, 0.12, 0.06], [0.14, -0.04, 0.09], [-0.03, -0.1, 0.08]]):
			var base := Vector3(q[0], top_y - 0.02, q[1])
			locks.append([base, base + Vector3(float(q[0]) * 0.6, float(q[2]), float(q[1]) * 0.5 + 0.04), 0.05])
		for sd in [1.0, -1.0]:
			locks.append([Vector3(0.235 * sd, line + 0.02, 0.06), Vector3(0.275 * sd, line - 0.1, 0.1), 0.045])
	elif style == "quiff":
		_quiff(c, t, col, top_y, line)
	elif style == "flow":
		_flow(c, h, t, col, line)
	elif style == "slick":
		# Peinado hacia atrás: volumen bajo que sube desde la frente y cae a la nuca.
		KC.loft(c, "Head", [KC.r(Vector3(0, top_y - 0.1, 0.0), 0.21, 0.21, 0.23, 0.8), KC.r(Vector3(0, top_y - 0.02, -0.01), 0.19, 0.19, 0.21, 1.0),
				KC.r(Vector3(0, top_y + 0.04, -0.03), 0.12, 0.13, 0.15, 1.1), KC.r(Vector3(0, top_y + 0.06, -0.04), 0.03, 0.03, 0.04, 1.15)], 10, col,
				{"cap_shade": 0.4})
		for i in 5:
			var x := (i - 2) * 0.06
			KC.seg(c, "Head", Vector3(x, line + 0.07, fz(t, x, line + 0.07, 0.006)), Vector3(x * 1.1, top_y + 0.05, -0.04),
					[[0.0, 0.012], [1.0, 0.012]], 4, 0.5, col.darkened(0.25), KC.FLAT)
	elif style == "side":
		# Corto, partidura a un lado: mechones del flequillo peinados hacia el otro.
		var part := 0.1
		for q in [[0.06, 0.09], [0.0, 0.1], [-0.07, 0.09], [-0.14, 0.07]]:
			var x: float = q[0]
			locks.append([Vector3(part, top_y - 0.06, fz(t, part, top_y - 0.06, 0.0)), Vector3(x - 0.08, line + float(q[1]) * 0.4, fz(t, x - 0.08, line + 0.05, 0.03)),
					0.05])
		KC.seg(c, "Head", Vector3(part, line + 0.04, fz(t, part, line + 0.04, 0.012)), Vector3(part * 0.6, top_y - 0.01, -0.06),
				[[0.0, 0.006], [1.0, 0.006]], 4, 0.6, col.darkened(0.4), KC.FLAT)
	if style in ["bob", "flow"] and not frog:
		for i in 7:
			var x := (i - 3) * 0.055
			locks.append([Vector3(x, fr_y + 0.03, fz(t, x, fr_y, 0.0)), Vector3(x * 1.04, fr_y - 0.105 - (i % 2) * 0.012, fz(t, x, fr_y - 0.08, 0.026)), 0.045])
	elif style == "bun":
		KC.loft(c, "Head", [KC.r(Vector3(0, top_y - 0.01, -0.05), 0.06, 0.06, 0.06, 0.8), KC.r(Vector3(0, top_y + 0.07, -0.05), 0.095, 0.095, 0.095, 1.0),
				KC.r(Vector3(0, top_y + 0.14, -0.05), 0.05, 0.05, 0.05, 1.1)], 7, col, {"jag": 0.08})
		for k in 5:
			var a := k * 1.3
			var base := Vector3(cos(a) * 0.05, top_y + 0.12, sin(a) * 0.05 - 0.05)
			locks.append([base, base + Vector3(cos(a) * 0.09, 0.09, sin(a) * 0.09), 0.03])
		for sd in [1.0, -1.0]:
			locks.append([Vector3(0.2 * sd, line + 0.04, 0.12), Vector3(0.27 * sd, line - 0.12, 0.14), 0.035])
	elif style == "long":
		for sd in [1.0, -1.0]:
			locks.append([Vector3(0.07 * sd, fr_y + 0.04, fz(t, 0.07, fr_y, 0.0)), Vector3(0.2 * sd, line - 0.22, fz(t, 0.18, line - 0.15, 0.03)), 0.06])
	if String(h.get("hat", {}).get("style", "")) != "":
		# Con gorra: los mechones que nacen bajo la copa no se dibujan (atravesarían la gorra).
		locks = locks.filter(func(l): return (l[0] as Vector3).y < top_y - 0.23)
	var k := 0
	for l in locks:
		var lc := col
		if String(h.hair.streak) != "" and style != "bob" and k == locks.size() - 2:
			lc = KC.col(h.hair.streak)
		KC.seg(c, "Head", l[0], l[1], [[0.0, l[2], 0.7], [0.5, float(l[2]) * 0.8, 1.05], [1.0, 0.006, 1.15]], 5, 0.45, lc, {"seed": 20 + k, "cap_shade": 0.4})
		k += 1
	if String(h.hair.streak) != "" and style == "bob":
		KC.seg(c, "Head", Vector3(-0.2, line + 0.06, 0.15), Vector3(-0.235, lo - 0.02, 0.13), [[0.0, 0.035], [0.8, 0.03], [1.0, 0.008]], 5, 0.5,
				KC.col(h.hair.streak), {"cap_shade": 0.6})


## Gorra con visera sobre el pelo (uniformes). `kepi`: quepí de copa recta que
## se angosta y se inclina hacia adelante (carabinero de 1927); `peaked`: gorra
## de plato, copa que se abre arriba. Banda, visera de charol, barboquejo sobre
## la visera e insignia al frente. Sigue el cráneo de la especie.
static func _hat(c: Dictionary, h: Dictionary, t: Array) -> void:
	var hat: Dictionary = h.get("hat", {})
	var style := String(hat.get("style", ""))
	if style == "":
		return
	var col := KC.col(hat.get("color"), Color("34452f"))
	var band := KC.col(hat.get("band"), col.darkened(0.3))
	var visor := KC.col(hat.get("visor"), Color("141416"))
	var top_y: float = t[t.size() - 1][0]
	var y0 := top_y - 0.225 # borde inferior: sobre las cejas, tapa la línea del pelo
	# Sección del cráneo a la altura del borde, agrandada para cubrir el pelo.
	var sec := [0.2, 0.2, 0.2, 0.0]
	for i in t.size() - 1:
		if y0 >= t[i][0] and y0 <= t[i + 1][0]:
			var q: float = (y0 - float(t[i][0])) / (float(t[i + 1][0]) - float(t[i][0]))
			sec = [lerpf(t[i][2], t[i + 1][2], q), lerpf(t[i][3], t[i + 1][3], q), lerpf(t[i][4], t[i + 1][4], q), lerpf(t[i][1], t[i + 1][1], q)]
	var w: float = sec[0] * 1.14
	var f: float = sec[1] * 1.22
	var b: float = sec[2] * 1.17
	var z0: float = sec[3]
	var hgt := 0.27
	var crown := []
	if style == "peaked":
		crown = [KC.r(Vector3(0, y0, z0), w, f, b, 0.75), KC.r(Vector3(0, y0 + hgt * 0.45, z0 - 0.01), w * 1.04, f * 1.04, b * 1.04, 0.95),
				KC.r(Vector3(0, y0 + hgt * 0.8, z0 + 0.0), w * 1.22, f * 1.24, b * 1.18, 1.1, {"e": 2.2}),
				KC.r(Vector3(0, y0 + hgt * 0.86, z0 + 0.0), w * 1.16, f * 1.18, b * 1.12, 1.15, {"e": 2.2})]
	else:
		crown = [KC.r(Vector3(0, y0, z0), w, f, b, 0.75), KC.r(Vector3(0, y0 + hgt * 0.5, z0 + 0.0), w * 0.93, f * 0.9, b * 0.94, 0.95),
				KC.r(Vector3(0, y0 + hgt - 0.05, z0 - 0.01), w * 0.8, f * 0.76, b * 0.84, 1.05),
				KC.r(Vector3(0, y0 + hgt - 0.03, z0 - 0.01), w * 0.74, f * 0.7, b * 0.78, 1.15)]
	KC.loft(c, "Head", crown, 9, col, {"cap_shade": 1.2})
	# Banda (de otro tono) por fuera de la copa.
	KC.loft(c, "Head", [KC.r(Vector3(0, y0 - 0.004, z0), w + 0.008, f + 0.008, b + 0.008, 0.8),
			KC.r(Vector3(0, y0 + 0.07, z0 + 0.002), w * 0.995 + 0.008, f * 0.99 + 0.008, b * 0.995 + 0.008, 1.0)], 9, band)
	# Visera de charol inclinada hacia abajo.
	var fz0: float = z0 + f
	KC.loft(c, "Head", [KC.r(Vector3(0, y0 + 0.004, fz0 - 0.03), w * 0.8, 0.01, 0.01, 0.9, {"e": 3.0}),
			KC.r(Vector3(0, y0 - 0.02, fz0 + 0.05), w * 0.72, 0.008, 0.008, 1.0, {"e": 3.0}),
			KC.r(Vector3(0, y0 - 0.045, fz0 + 0.1), w * 0.55, 0.008, 0.008, 1.1, {"e": 3.0})], 6, visor, {"axis": "z", "paint": 0.0})
	# Barboquejo sobre la banda, de sien a sien por el frente.
	var strap := String(hat.get("strap", "#141416"))
	if strap != "":
		var pts := []
		for k in 6:
			var a := lerpf(0.2, PI - 0.2, k / 5.0)
			pts.append(Vector3(cos(a) * (w + 0.014), y0 + 0.03, z0 + sin(a) * (f + 0.014)))
		KC.sweep(c, "Head", pts, 0.008, 4, KC.col(strap), KC.FLAT)
	# Insignia al frente de la copa.
	var badge := String(hat.get("badge", "#d2a63c"))
	if badge != "":
		var by := y0 + 0.13
		KC.disc(c, "Head", Vector3(0, by, z0 + f * 0.95 + 0.018), Vector3(0, 0.1, 1), 0.034, 1.0, KC.col(badge), 6, 0.012)


## Afro grande: un volumen casi esférico, más ancho que los hombros, que deja la
## cara a la vista (anillos abiertos al frente bajo la frente) y baja en patillas
## gruesas hasta la mandíbula. Rebota un poco con el movimiento.
static func _afro(c: Dictionary, t: Array, col: Color) -> void:
	var bone := KC.dyn(c, "afro", "Head", Vector3(0, 1.95, -0.04), Vector3(0, 2.35, -0.04),
			{"stiffness": 46.0, "damping": 0.25, "gravity": 0.0, "limit": 0.18})
	var face := func(o: float) -> Vector2:
		return Vector2(PI * 0.5 + o, PI * 0.5 - o + TAU)
	# [y, z centro, semiancho, frente, atrás, apertura frontal, shade, hueso]
	var rows := [[1.6, -0.08, 0.22, 0.12, 0.25, 1.25, 0.75, "Head"], [1.72, -0.07, 0.36, 0.2, 0.37, 1.1, 0.9, "Head"],
			[1.86, -0.05, 0.45, 0.27, 0.44, 0.85, 1.0, "Head"], [1.98, -0.03, 0.5, 0.34, 0.47, 0.0, 1.0, ["Head", bone, 0.4]],
			[2.14, -0.03, 0.51, 0.41, 0.47, 0.0, 1.05, bone], [2.3, -0.04, 0.47, 0.38, 0.44, 0.0, 1.1, bone],
			[2.43, -0.05, 0.37, 0.3, 0.35, 0.0, 1.15, bone], [2.52, -0.05, 0.21, 0.17, 0.2, 0.0, 1.2, bone],
			[2.55, -0.05, 0.05, 0.04, 0.05, 0.0, 1.2, bone]]
	var rings := []
	var bones := []
	for q in rows:
		rings.append(KC.r(Vector3(0, q[0], q[1]), q[2], q[3], q[4], q[6], {"arc": face.call(q[5])}))
		bones.append(q[7])
	KC.loft(c, "Head", rings, 14, col, {"arc": face.call(1.1), "thickness": 0.05, "inner_shade": 0.25, "jag": 0.06, "seed": 21, "cap_shade": 0.5}, bones)
	# Borde sobre la frente y patillas.
	var line := 1.94
	for i in 7:
		var x := (i - 3) * 0.07
		KC.seg(c, "Head", Vector3(x, line + 0.1, fz(t, x, line, 0.0) - 0.02), Vector3(x * 1.05, line - 0.03, fz(t, x, line - 0.03, 0.03)),
				[[0.0, 0.06, 0.8], [0.6, 0.05, 1.0], [1.0, 0.012, 1.1]], 5, 0.6, col, {"seed": 50 + i, "cap_shade": 0.4})
	for sd in [1.0, -1.0]:
		KC.seg(c, "Head", Vector3(0.235 * sd, 1.9, 0.02), Vector3(0.235 * sd, 1.64, 0.07), [[0.0, 0.05, 0.6], [0.7, 0.042, 0.65], [1.0, 0.02, 0.6]],
				5, 0.55, col, {"cap_shade": 0.5})


## Jopo: costados cortos y un volumen alto peinado hacia adelante y arriba, que
## rebota con el movimiento (hueso dinámico).
static func _quiff(c: Dictionary, t: Array, col: Color, top_y: float, line: float) -> void:
	var bone := KC.dyn(c, "quiff", "Head", Vector3(0, top_y - 0.08, 0.02), Vector3(0, top_y + 0.13, 0.17),
			{"stiffness": 38.0, "damping": 0.2, "gravity": 0.0, "limit": 0.4})
	var mass := [KC.r(Vector3(0, top_y - 0.12, -0.01), 0.215, 0.2, 0.205, 0.75), KC.r(Vector3(0, top_y - 0.03, 0.02), 0.205, 0.215, 0.17, 0.95),
			KC.r(Vector3(0, top_y + 0.04, 0.07), 0.17, 0.2, 0.12, 1.05), KC.r(Vector3(0, top_y + 0.09, 0.12), 0.115, 0.15, 0.08, 1.15),
			KC.r(Vector3(0, top_y + 0.12, 0.16), 0.04, 0.06, 0.035, 1.2)]
	KC.loft(c, "Head", mass, 9, col, {"jag": 0.07, "seed": 14, "cap_shade": 0.4}, ["Head", "Head", ["Head", bone, 0.6], bone, bone])
	# Mechones que suben desde la frente y puntas sobre el volumen.
	var k := 0
	for q in [[-0.16, 0.05, -0.03], [-0.09, 0.09, 0.0], [-0.02, 0.11, 0.02], [0.06, 0.1, 0.03], [0.13, 0.07, 0.05], [0.18, 0.03, 0.04]]:
		var x: float = q[0]
		var root := Vector3(x, line + 0.05, fz(t, x, line + 0.05, -0.01))
		KC.seg(c, bone if absf(x) < 0.1 else "Head", root, Vector3(x * 0.9 + float(q[2]), top_y + float(q[1]), float(root.z) + 0.05 + float(q[1]) * 0.5),
				[[0.0, 0.055, 0.7], [0.5, 0.05, 1.05], [1.0, 0.006, 1.2]], 5, 0.5, col, {"seed": 30 + k, "cap_shade": 0.4})
		k += 1
	for q in [[-0.1, -0.02, 0.1], [0.08, 0.0, 0.12], [0.0, -0.1, 0.08]]:
		var base := Vector3(q[0], top_y + 0.02, float(q[1]) + 0.04)
		KC.seg(c, bone, base, base + Vector3(float(q[0]) * 0.5, float(q[2]), -0.05), [[0.0, 0.045, 0.8], [0.5, 0.036, 1.05], [1.0, 0.005, 1.2]], 5, 0.5, col,
				{"seed": 40 + k, "cap_shade": 0.4})
		k += 1


## Melena larga: una cortina que baja de la nuca hasta la cintura en dos tramos
## dinámicos, más dos mechones delanteros que caen sobre los hombros.
static func _flow(c: Dictionary, h: Dictionary, t: Array, col: Color, line: float) -> void:
	var soft := {"stiffness": 9.0, "damping": 0.1, "gravity": 9.0, "limit": 1.0}
	var b1 := KC.dyn(c, "hair1", "Head", Vector3(0, 1.5, -0.13), Vector3(0, 1.28, -0.15), soft)
	var b2 := KC.dyn(c, "hair2", b1, Vector3(0, 1.28, -0.15), Vector3(0, 1.1, -0.14), soft.merged({"stiffness": 7.0}, true))
	var back := func(o: float) -> Vector2:
		return Vector2(PI * 0.5 + o, PI * 0.5 - o + TAU)
	# Arranca bajo la cortina de la cabeza con su mismo ancho (sin escalón) y se
	# abre al caer sobre los hombros.
	var rows := [[1.66, 0.0, 0.2, 0.17, 0.168, 1.25, "Head", 0.9], [1.58, -0.01, 0.184, 0.15, 0.152, 1.4, "Head", 0.95],
			[1.5, -0.03, 0.2, 0.14, 0.16, 1.55, ["Head", b1, 0.4], 1.0],
			[1.4, -0.04, 0.218, 0.1, 0.168, 1.72, b1, 1.05], [1.28, -0.04, 0.212, 0.08, 0.16, 1.8, [b1, b2, 0.5], 1.0],
			[1.18, -0.04, 0.18, 0.06, 0.15, 1.85, b2, 0.95], [1.1, -0.04, 0.12, 0.05, 0.13, 1.9, b2, 0.8]]
	var rings := []
	var bones := []
	for q in rows:
		rings.append(KC.r(Vector3(0, q[0], q[1]), q[2], q[3], q[4], q[7], {"arc": back.call(q[5])}))
		bones.append(q[6])
	KC.loft(c, "Head", rings, 12, col, {"arc": back.call(1.5), "thickness": 0.04, "inner_shade": 0.3, "jag": 0.035, "seed": 11}, bones)
	# Mechones delanteros (el izquierdo lleva el color del mechón teñido).
	for sd in [1.0, -1.0]:
		var root := Vector3(0.215 * sd, line - 0.16, 0.1)
		var tip := Vector3(0.2 * sd, 1.36, 0.15)
		var bone := KC.dyn(c, "lock" + ("L" if sd > 0 else "R"), "Head", root, tip, soft.merged({"stiffness": 12.0}, true))
		var lc := KC.col(h.hair.streak, col) if sd > 0 else col
		KC.seg(c, bone, root + Vector3(0, 0.1, 0), tip, [[0.0, 0.05, 0.85], [0.6, 0.045, 1.05], [1.0, 0.01, 1.1]], 6, 0.55, lc, {"cap_shade": 0.5})


static func _glasses(c: Dictionary, h: Dictionary) -> void:
	var kind := String(h.glasses)
	if kind == "":
		return
	var col := KC.col(h.glasses_color)
	var sp: String = c.spec.species
	var t: Array = c.table
	var ex := 0.1
	var ey := 1.79
	var ez: float = fz(t, ex, ey, 0.03)
	var r := 0.062
	var rim := 0.0075
	if kind == "thick":
		r = 0.07
		rim = 0.016
		ez += 0.006
	elif kind == "sun":
		# Lentes de sol: marco fino y vidrio oscuro relleno, algo más grandes.
		r = 0.068
		rim = 0.01
		ez += 0.008
	if sp == "frog":
		ex = 0.175
		ey = 1.95
		ez = 0.2
		r = 0.1
	elif sp == "rat":
		ex = 0.092
		ey = 1.765
		ez = fz(t, ex, ey, 0.035)
		r = 0.05
	for sd in [1.0, -1.0]:
		var ctr := Vector3(ex * sd, ey, ez)
		var pts := []
		if kind == "round":
			pts = _circle(ctr, Vector3(0, 0, 1), r, 10)
		else:
			var hw := r * 1.15
			var hh := r * 0.72
			var lift := hh * 0.45 if kind == "cateye" else 0.0
			pts = [ctr + Vector3(-hw * sd, hh, 0), ctr + Vector3(hw * sd, hh + lift, 0), ctr + Vector3(hw * sd, -hh, 0),
					ctr + Vector3(-hw * sd, -hh, 0), ctr + Vector3(-hw * sd, hh, 0)]
		KC.sweep(c, "Head", pts, rim, 4, col, KC.FLAT)
		if kind == "sun":
			plate(c, ctr + Vector3(0, 0, -0.006), 0.0, 0.0, r * 1.12, r * 0.7, r * 0.78, Color("15151a"), 0.01, 10)
			plate(c, ctr + Vector3(-r * 0.4 * sd, r * 0.3, 0.006), 0.0, 0.0, r * 0.22, r * 0.1, r * 0.1, Color("4a4e58"), 0.004, 6)
		KC.seg(c, "Head", ctr + Vector3(r * 1.1 * sd, 0.01, 0), Vector3((ex + r * 1.9) * sd, ey + 0.01, ez - 0.2), [[0.0, 0.006], [1.0, 0.006]], 4, 1.0, col, KC.FLAT)
	KC.seg(c, "Head", Vector3(-(ex - r), ey + 0.01, ez), Vector3(ex - r, ey + 0.01, ez), [[0.0, maxf(rim * 0.8, 0.006)], [1.0, maxf(rim * 0.8, 0.006)]], 4, 1.0,
			col, KC.FLAT)


## Mano en el hueso Hand (centro en x = ±0,287, y ≈ 0,8). Mitón con pulgar;
## ranas con dedos largos, ratas con garras.
static func hand(c: Dictionary, side: String, sd: float) -> void:
	var sp: String = c.spec.species
	var bone := side + "Hand"
	var x: float = 0.287 * sd
	var col: Color = Color("d79c9a") if sp == "rat" else c.skin
	col = KC.col(c.spec.get("gloves", ""), col) # guantes (uniformes): la mano entera del color del guante
	var k := 1.05 if sp == "rat" else 1.2
	KC.loft(c, bone, [KC.r(Vector3(x, 0.895, 0.004), 0.03 * k, 0.042 * k, 0.04 * k, 0.8), KC.r(Vector3(x, 0.83, 0.008), 0.036 * k, 0.058 * k, 0.05 * k, 1.0),
			KC.r(Vector3(x, 0.76, 0.012), 0.032 * k, 0.052 * k, 0.044 * k, 1.0), KC.r(Vector3(x, 0.715, 0.014), 0.018, 0.028, 0.024, 0.9)], 7, col,
			{"paint": 0.02})
	KC.seg(c, bone, Vector3(x - 0.012 * sd, 0.86, 0.045), Vector3(x - 0.02 * sd, 0.795, 0.07), [[0.0, 0.017], [1.0, 0.012]], 5, 1.0, col, {"paint": 0.0})
	if sp == "frog":
		for i in 3:
			var a := Vector3(x, 0.74, -0.02 + i * 0.03)
			KC.seg(c, bone, a, a + Vector3(0, -0.075, (i - 1) * 0.02), [[0.0, 0.014], [0.8, 0.012], [1.0, 0.017]], 5, 1.0, col, {"paint": 0.0})
	elif sp == "rat":
		for i in 3:
			var a := Vector3(x, 0.73, -0.016 + i * 0.026)
			KC.seg(c, bone, a, a + Vector3(0, -0.06, (i - 1) * 0.012), [[0.0, 0.011], [1.0, 0.001]], 4, 1.0, Color("efe8d6"), {"paint": 0.0})
