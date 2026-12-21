extends RefCounted
## Piezas de personaje reutilizables (estilo Facetado Andino) sobre rig-humanoid-01.
## Cada función agrega piezas rígidas a `parts` (ver Rig.part / Rig.skinned_mesh).

const Rig := preload("res://asset-library/characters/rig-humanoid-01/source/generator.gd")


static func add(parts: Array, mesh: PrimitiveMesh, bone: String, pos: Vector3, mat: Material,
		scl := Vector3.ONE, rot := Vector3.ZERO) -> void:
	parts.append(Rig.part(mesh, bone, pos, mat, scl, rot))


static func torus(inner: float, outer: float, rings := 12, ring_segments := 5) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = rings
	m.ring_segments = ring_segments
	return m


## Punto sobre la superficie de una cabeza esférica (centro c, radio r), mirando a +Z.
static func on_head(c: Vector3, r: float, x: float, y: float, lift := 0.0) -> Vector3:
	var z := sqrt(maxf(r * r - x * x - y * y, 0.0))
	return c + Vector3(x, y, z + lift)


## Ojos kawaii pegados a la piel: óvalo oscuro aplanado con dos brillos.
static func kawaii_eyes(parts: Array, c: Vector3, r: float, dark: Material, white: Material,
		spacing := 0.105, height := 0.03, size := 0.075) -> void:
	for s in [1.0, -1.0]:
		var p := on_head(c, r, spacing * s, height, -0.012)
		add(parts, Rig.sph(size, 8, 5), "Head", p, dark, Vector3(1.0, 1.3, 0.32))
		add(parts, Rig.sph(size * 0.32, 6, 3), "Head", p + Vector3(size * 0.32 * -s, size * 0.45, size * 0.3), white)
		add(parts, Rig.sph(size * 0.15, 5, 3), "Head", p + Vector3(size * 0.25 * s, -size * 0.35, size * 0.3), white)


## Racimo de rulos (esferas) sobre una zona de la cabeza. Determinista por semilla.
static func curls(parts: Array, c: Vector3, r: float, mat: Material, count: int, seed: int,
		min_y: float, size := 0.075, spread := 1.0, back_bias := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 12:
		tries += 1
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1) - back_bias)
		if dir.length() < 0.2:
			continue
		dir = dir.normalized()
		if dir.y < min_y or dir.z > 0.55 or (dir.z > 0.3 and dir.y < 0.25): # no tapar la cara
			continue
		var s := size * rng.randf_range(0.75, 1.25)
		add(parts, Rig.sph(s, 6, 4), "Head", c + dir * r * spread, mat)
		placed += 1


## Tres franjas blancas a lo largo de un segmento de brazo (lado exterior).
static func stripes(parts: Array, bone: String, top: Vector3, bottom: Vector3, side: float,
		radius: float, mat: Material) -> void:
	var length := top.distance_to(bottom)
	var mid := (top + bottom) * 0.5
	for k in 3:
		var dz := (k - 1) * 0.022
		add(parts, Rig.box(Vector3(0.012, length, 0.011)), bone,
				mid + Vector3(side * (radius + 0.002), 0, dz), mat)


## Anteojos redondos de marco fino.
static func glasses(parts: Array, c: Vector3, r: float, frame: Material, spacing := 0.105, height := 0.03,
		ring := 0.068) -> void:
	for s in [1.0, -1.0]:
		var p := on_head(c, r, spacing * s, height, 0.025)
		add(parts, torus(ring * 0.86, ring, 14, 4), "Head", p, frame, Vector3.ONE, Vector3(90, 0, 0))
		# Patilla: desde el borde exterior del aro hasta la oreja (no cruza el ojo).
		var edge := p + Vector3(ring * s, 0, -0.01)
		var temple := c + Vector3(r * 0.98 * s, height, -r * 0.1)
		var d := temple - edge
		add(parts, Rig.box(Vector3(0.01, 0.012, d.length())), "Head", (edge + temple) * 0.5, frame,
				Vector3.ONE, Vector3(0, rad_to_deg(atan2(d.x, d.z)), 0))
	add(parts, Rig.box(Vector3(0.07, 0.012, 0.012)), "Head", on_head(c, r, 0, height + 0.005, 0.03), frame)


# --- Ropa paramétrica ------------------------------------------------------
# Medidas del cuerpo sobre el rig sin escalar. Cada personaje parte de BODY y
# ajusta lo que necesite con body({...}).

const BODY := {
	"lx": 0.1, # separación de las piernas (x)
	"thigh": 0.088, "shin": 0.07, # radios de muslo y canilla
	"hip": 0.18, "waist": 0.19, "chest": 0.215, "depth": 0.74, # torso (depth = escala z)
	"sx": 0.235, "arm": 0.066, "fore": 0.058, "hand": 0.058, # hombros y brazos
	"belly": 0.0, # panza extra (radio de la esfera); 0 = sin panza
}


static func body(over := {}) -> Dictionary:
	return BODY.merged(over, true)


static func _side(s: float) -> String:
	return "Left" if s > 0 else "Right"


## Muslos y canillas. `shin_mat` permite medias o pelaje bajo una falda corta.
static func legs(parts: Array, b: Dictionary, mat: Material, shin_mat: Material = null,
		thigh_mat: Material = null) -> void:
	for s in [1.0, -1.0]:
		var x: float = b.lx * s
		var t: float = b.thigh
		var sh: float = b.shin
		add(parts, Rig.cyl(t, t * 0.84, 0.43, 7), _side(s) + "UpperLeg", Vector3(x, 0.69, 0),
				thigh_mat if thigh_mat else mat)
		add(parts, Rig.cyl(t * 0.84, sh, 0.4, 6), _side(s) + "LowerLeg", Vector3(x, 0.29, 0),
				shin_mat if shin_mat else mat)


## Parche plano sobre una pierna (rotura, rodilla). `knee` = true en la rodilla, si no en el muslo.
static func leg_patch(parts: Array, b: Dictionary, s: float, knee: bool, mat: Material, size := 0.05,
		dy := 0.0) -> void:
	var x: float = b.lx * s
	if knee:
		var r: float = b.thigh * 0.84
		add(parts, Rig.sph(size, 6, 3), _side(s) + "LowerLeg", Vector3(x, 0.46 + dy, r - 0.006), mat,
				Vector3(1.0, 1.15, 0.35))
	else:
		add(parts, Rig.sph(size, 6, 3), _side(s) + "UpperLeg", Vector3(x + 0.01 * s, 0.68 + dy, b.thigh * 0.92 - 0.006), mat,
				Vector3(1.0, 1.3, 0.35))


## Anillo (puño, basta, pretina) alrededor de un hueso.
static func ring(parts: Array, bone: String, pos: Vector3, r: float, h: float, mat: Material,
		depth := 1.0, segments := 7) -> void:
	add(parts, Rig.cyl(r, r, h, segments), bone, pos, mat, Vector3(1, 1, depth))


## Basta de pantalón (o puño de jogger) en ambas piernas.
static func cuffs(parts: Array, b: Dictionary, mat: Material, y := 0.13, extra := 0.008, h := 0.06) -> void:
	for s in [1.0, -1.0]:
		ring(parts, _side(s) + "LowerLeg", Vector3(b.lx * s, y, 0), float(b.shin) + extra, h, mat)


## Calzado. style: sneaker, dress, boot, combat, heel, flat, slipon.
## `accent` = cordones / hebillas / franja (opcional).
static func shoes(parts: Array, b: Dictionary, style: String, mat: Material, sole: Material,
		accent: Material = null) -> void:
	for s in [1.0, -1.0]:
		var x: float = b.lx * s
		var foot := _side(s) + "Foot"
		var shin := _side(s) + "LowerLeg"
		match style:
			"sneaker", "slipon":
				add(parts, Rig.box(Vector3(0.15, 0.085, 0.27)), foot, Vector3(x, 0.075, 0.035), mat)
				add(parts, Rig.sph(0.075, 6, 3), foot, Vector3(x, 0.065, 0.16), mat, Vector3(1, 0.6, 1.05))
				add(parts, Rig.box(Vector3(0.16, 0.035, 0.31)), foot, Vector3(x, 0.018, 0.05), sole)
				if accent and style == "sneaker":
					add(parts, Rig.box(Vector3(0.07, 0.014, 0.1)), foot, Vector3(x, 0.122, 0.09), accent,
							Vector3.ONE, Vector3(-18, 0, 0))
				elif accent:
					add(parts, Rig.box(Vector3(0.162, 0.02, 0.312)), foot, Vector3(x, 0.042, 0.05), accent)
			"dress":
				add(parts, Rig.box(Vector3(0.13, 0.075, 0.26)), foot, Vector3(x, 0.062, 0.04), mat)
				add(parts, Rig.sph(0.066, 6, 3), foot, Vector3(x, 0.052, 0.165), mat, Vector3(1, 0.55, 1.15))
				add(parts, Rig.box(Vector3(0.135, 0.022, 0.3)), foot, Vector3(x, 0.011, 0.05), sole)
			"boot", "combat":
				var tall := 0.3 if style == "combat" else 0.22
				var sole_h := 0.06 if style == "combat" else 0.04
				var r: float = maxf(b.shin, 0.064) + 0.018
				add(parts, Rig.cyl(r + 0.008, r, tall, 7), shin, Vector3(x, 0.07 + tall * 0.5, 0.005), mat)
				add(parts, Rig.box(Vector3(0.165, 0.11, 0.29)), foot, Vector3(x, sole_h + 0.05, 0.04), mat)
				add(parts, Rig.sph(0.08, 6, 3), foot, Vector3(x, sole_h + 0.04, 0.165), mat, Vector3(1, 0.7, 1))
				add(parts, Rig.box(Vector3(0.18, sole_h, 0.33)), foot, Vector3(x, sole_h * 0.5, 0.055), sole)
				if accent:
					var n := 4 if style == "combat" else 3
					for k in n:
						add(parts, Rig.box(Vector3(0.06, 0.012, 0.012)), shin,
								Vector3(x, 0.15 + k * 0.05, r + 0.012), accent)
					if style == "combat":
						ring(parts, shin, Vector3(x, 0.07 + tall - 0.03, 0.005), r + 0.014, 0.025, accent)
			"heel":
				add(parts, Rig.box(Vector3(0.1, 0.07, 0.2)), foot, Vector3(x, 0.085, 0.06), mat,
						Vector3.ONE, Vector3(18, 0, 0))
				add(parts, Rig.sph(0.055, 6, 3), foot, Vector3(x, 0.05, 0.15), mat, Vector3(1, 0.6, 1.2))
				add(parts, Rig.cyl(0.014, 0.02, 0.07, 5), foot, Vector3(x, 0.035, -0.03), sole)
				add(parts, Rig.cyl(b.shin + 0.006, b.shin + 0.004, 0.08, 6), shin, Vector3(x, 0.13, 0), mat)
			"flat":
				add(parts, Rig.box(Vector3(0.125, 0.05, 0.25)), foot, Vector3(x, 0.03, 0.05), mat)
				add(parts, Rig.sph(0.062, 6, 3), foot, Vector3(x, 0.03, 0.16), mat, Vector3(1, 0.5, 1.1))


## Pelvis y torso (cintura + pecho + hombros). `belly` agrega una panza al frente.
static func torso(parts: Array, b: Dictionary, mat: Material, pelvis: Material = null) -> void:
	var d: float = b.depth
	var w: float = b.waist
	var c: float = b.chest
	if pelvis:
		add(parts, Rig.cyl(w * 0.98, b.hip, 0.2, 8), "Hips", Vector3(0, 0.92, 0), pelvis, Vector3(1, 1, d))
	add(parts, Rig.cyl(w * 1.02, w, 0.22, 8), "Spine", Vector3(0, 1.12, 0), mat, Vector3(1, 1, d))
	add(parts, Rig.cyl(c, w * 1.02, 0.28, 8), "Chest", Vector3(0, 1.33, 0), mat, Vector3(1, 1, d * 0.96))
	for s in [1.0, -1.0]:
		add(parts, Rig.sph(float(b.arm) * 1.4, 6, 4), "Chest", Vector3(b.sx * s, 1.4, 0), mat)
	if b.belly > 0.0:
		add(parts, Rig.sph(b.belly, 7, 5), "Spine", Vector3(0, 1.1, w * d * 0.55), mat, Vector3(1.15, 1.0, 0.8))


## Z del frente del pecho/cintura (para pegar paneles, botones y cierres).
static func front_z(b: Dictionary, chest := true) -> float:
	return (float(b.chest) * 0.96 if chest else float(b.waist)) * float(b.depth)


## Brazos. sleeve: long, short, rolled, none. Las manos son de `hand_mat`.
static func arms(parts: Array, b: Dictionary, mat: Material, skin: Material, hand_mat: Material,
		sleeve := "long", cuff: Material = null) -> void:
	for s in [1.0, -1.0]:
		var up := _side(s) + "UpperArm"
		var lo := _side(s) + "LowerArm"
		var a: float = b.arm
		var f: float = b.fore
		if sleeve == "long" or sleeve == "rolled":
			add(parts, Rig.cyl(a, a * 0.92, 0.3, 6), up, Vector3(0.26 * s, 1.25, 0), mat)
		else:
			add(parts, Rig.cyl(a * 0.82, a * 0.78, 0.3, 6), up, Vector3(0.26 * s, 1.25, 0), skin)
			if sleeve == "short":
				add(parts, Rig.cyl(a * 1.05, a * 1.12, 0.16, 6), up, Vector3(0.262 * s, 1.32, 0), mat)
		if sleeve == "long":
			add(parts, Rig.cyl(f, f * 0.92, 0.25, 6), lo, Vector3(0.277 * s, 0.99, 0), mat)
			if cuff:
				ring(parts, lo, Vector3(0.283 * s, 0.885, 0), f * 0.98, 0.05, cuff, 1.0, 6)
		else:
			add(parts, Rig.cyl(f * 0.85, f * 0.75, 0.25, 6), lo, Vector3(0.277 * s, 0.99, 0), skin)
			if sleeve == "rolled":
				ring(parts, lo, Vector3(0.272 * s, 1.07, 0), f * 1.08, 0.07, cuff if cuff else mat, 1.0, 6)
		add(parts, Rig.sph(b.hand, 6, 4), _side(s) + "Hand", Vector3(0.287 * s, 0.82, 0.005), hand_mat,
				Vector3(0.85, 1.1, 0.95))


## Dedos (cilindros) bajo cada mano: ranas, ratas con garras.
static func fingers(parts: Array, b: Dictionary, mat: Material, count := 3, length := 0.07,
		radius := 0.014, tip: Material = null) -> void:
	for s in [1.0, -1.0]:
		for k in count:
			var dz := (k - (count - 1) * 0.5) * radius * 2.0
			var p := Vector3(0.29 * s, 0.82 - float(b.hand) * 0.9 - length * 0.4, 0.01 + dz)
			add(parts, Rig.cyl(radius * 0.8, radius, length, 4), _side(s) + "Hand", p, mat)
			if tip:
				add(parts, Rig.cyl(0.0, radius * 0.7, 0.03, 4), _side(s) + "Hand", p + Vector3(0, -length * 0.5 - 0.012, 0),
						tip, Vector3.ONE, Vector3(180, 0, 0))


## Frente abierto (chaqueta, cárdigan, abrigo): panel interior en V y solapas.
## `top`/`bottom` = alturas del panel; `width` = ancho arriba.
static func open_front(parts: Array, b: Dictionary, inner: Material, outer: Material, width := 0.13,
		top := 1.46, bottom := 1.0, lapels := true) -> void:
	var zc := front_z(b) + 0.004
	var zw := front_z(b, false) + 0.004
	var split := 1.2
	add(parts, Rig.box(Vector3(width, top - split, 0.02)), "Chest", Vector3(0, (top + split) * 0.5, zc), inner)
	add(parts, Rig.box(Vector3(width * 0.55, split - bottom, 0.02)), "Spine", Vector3(0, (split + bottom) * 0.5, zw), inner)
	if lapels:
		for s in [1.0, -1.0]:
			add(parts, Rig.box(Vector3(0.055, 0.2, 0.025)), "Chest", Vector3((width * 0.5 - 0.005) * s, top - 0.1, zc + 0.008),
					outer, Vector3.ONE, Vector3(0, 0, -16 * s))


## Faldón de abrigo/chaqueta larga: una pieza por muslo (se mueve con la pierna)
## y un panel trasero en la cadera. `bottom` = altura del ruedo.
static func coat_skirt(parts: Array, b: Dictionary, mat: Material, bottom := 0.5, open := true) -> void:
	var top := 0.96
	var h := top - bottom
	var r: float = b.hip
	for s in [1.0, -1.0]:
		var p := Vector3(b.lx * s * 1.35, top - h * 0.5, 0)
		add(parts, Rig.cyl(r * 0.6, r * 0.72, h, 6), _side(s) + "UpperLeg", p, mat, Vector3(1, 1, 1.3))
		if not open:
			add(parts, Rig.box(Vector3(0.1, h, 0.02)), _side(s) + "UpperLeg", Vector3(0.04 * s, top - h * 0.5, r * 0.85), mat)
	add(parts, Rig.box(Vector3(r * 1.6, h * 0.9, 0.04)), "Hips", Vector3(0, top - h * 0.45, -r * 0.78), mat,
			Vector3.ONE, Vector3(-6, 0, 0))


## Falda corta/acampanada sobre la cadera.
static func skirt(parts: Array, b: Dictionary, mat: Material, bottom := 0.7, flare := 1.25, top := 1.0) -> void:
	var h := top - bottom
	add(parts, Rig.cyl(b.hip, float(b.hip) * flare, h, 8), "Hips", Vector3(0, top - h * 0.5, 0), mat,
			Vector3(1, 1, float(b.depth) + 0.08))


## Cuello de camisa: dos puntas sobre el pecho.
static func collar(parts: Array, b: Dictionary, mat: Material, spread := 0.05, y := 1.46) -> void:
	var z := front_z(b) - 0.01
	for s in [1.0, -1.0]:
		add(parts, Rig.box(Vector3(0.07, 0.05, 0.02)), "Chest", Vector3(spread * s, y, z), mat,
				Vector3.ONE, Vector3(-20, 0, 35 * s))


## Corbata (nudo y hoja).
static func tie(parts: Array, b: Dictionary, mat: Material, length := 0.3, loose := 0.0) -> void:
	var z := front_z(b) + 0.012
	add(parts, Rig.box(Vector3(0.045, 0.04, 0.025)), "Chest", Vector3(0, 1.43 - loose, z), mat)
	add(parts, Rig.box(Vector3(0.055, length, 0.018)), "Chest", Vector3(0.01 * signf(loose), 1.41 - loose - length * 0.5, z + 0.004), mat,
			Vector3.ONE, Vector3(0, 0, loose * 40.0))


## Correa cruzada (bolso, mochila) del hombro `s` a la cadera opuesta.
static func strap(parts: Array, b: Dictionary, s: float, mat: Material, back := false) -> void:
	var z := (front_z(b) + 0.012) * (-1.0 if back else 1.0)
	add(parts, Rig.box(Vector3(0.035, 0.5, 0.012)), "Chest", Vector3(0.02 * s, 1.24, z), mat,
			Vector3.ONE, Vector3(0, 0, 33 * s))
	add(parts, Rig.box(Vector3(0.035, 0.14, 0.05)), "Chest", Vector3(0.17 * s, 1.44, 0), mat)


## Ojos de caricatura: esclerótica blanca, iris, brillo y párpado superior.
## `lid` = 0 (abierto) … 0.6 (cansado). `size` = radio del ojo.
static func toon_eyes(parts: Array, c: Vector3, r: float, white: Material, iris: Material, lid_mat: Material,
		spacing := 0.09, height := 0.02, size := 0.05, lid := 0.15, iris_scale := 0.62) -> void:
	for s in [1.0, -1.0]:
		var p := on_head(c, r, spacing * s, height, -0.018)
		add(parts, Rig.sph(size, 8, 5), "Head", p, white, Vector3(0.95, 1.15, 0.45))
		var ip := p + Vector3(-0.004 * s, -size * 0.08, size * 0.2)
		add(parts, Rig.sph(size * iris_scale, 7, 4), "Head", ip, iris, Vector3(1, 1.1, 0.4))
		add(parts, Rig.sph(size * 0.17, 5, 3), "Head", ip + Vector3(size * 0.2 * s, size * 0.25, size * 0.14), white)
		# Párpado: casquete del color del delineado que baja según `lid`.
		add(parts, Rig.box(Vector3(size * 2.1, size * (0.18 + lid * 1.1), 0.02)), "Head",
				p + Vector3(0, size * (1.05 - lid * 0.55), size * 0.32), lid_mat, Vector3.ONE, Vector3(-12, 0, 0))


## Escala las piezas desde `from` hasta el final alrededor de `pivot` (p. ej.
## agrandar la cabeza sin rehacer sus medidas).
static func scale_parts(parts: Array, from: int, pivot: Vector3, k: float) -> void:
	var t := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), pivot - pivot * k)
	for i in range(from, parts.size()):
		parts[i].xform = t * parts[i].xform


## Escala no uniforme (por eje) de las piezas desde `from` alrededor de `pivot`.
static func scale_parts_xyz(parts: Array, from: int, pivot: Vector3, k: Vector3) -> void:
	var t := Transform3D(Basis.from_scale(k), pivot - pivot * k)
	for i in range(from, parts.size()):
		parts[i].xform = t * parts[i].xform


## Rota las piezas desde `from` alrededor de `pivot` (grados, como Rig.part).
static func rotate_parts(parts: Array, from: int, pivot: Vector3, deg: Vector3) -> void:
	var b := Basis.from_euler(deg * PI / 180.0)
	var t := Transform3D(b, pivot - b * pivot)
	for i in range(from, parts.size()):
		parts[i].xform = t * parts[i].xform
