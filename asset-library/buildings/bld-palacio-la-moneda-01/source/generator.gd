extends RefCounted
## Palacio de La Moneda (Santiago Centro, Joaquín Toesca, 1784–1805).
## Planta y patios ajustados a OpenStreetMap (relation 394238: 103,1 × 112,1 m;
## Patio de los Cañones, Patio de los Naranjos, Patio de las Camelias y Patio de
## los Canelos en sus posiciones reales). Neoclásico largo y bajo de 2 pisos:
## estuco crema-marfil, zócalo de piedra gris-arena, molduras marfil, techos
## planos gris pizarra tras una balaustrada con remates.
## - Norte (+Z, calle Moneda / Plaza de la Constitución): cuerpo central saliente
##   de 3 pisos con 4 pares de columnas toscanas, portón arqueado con reja hacia
##   el Patio de los Cañones, 3 ventanas con frontoncillos, cornisa y balaustrada.
## - Sur (−Z, Alameda / Plaza de la Ciudadanía): cuerpo central de 3 vanos con
##   columnas pareadas, Puerta de la Alameda, balcones de fierro, ático con
##   balaustrada, remates y medallón.
## - Este (−X, Morandé) y oeste (+X, Teatinos): ritmo continuo de pilastras,
##   rejas en el piso 1 y balcones en el piso 2; portón histórico de Morandé 80.
## Pivote en el centro de la base (y = 0); fachada principal (norte) hacia +Z.
## En el mundo se rota 187,6° (frente al norte). Las banderas las pone el mundo.

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")
const Arch := preload("res://asset-library/architecture-details/arch-arched-opening-01/source/generator.gd")

const DEFAULTS := {
	"wall_color": "#e2d8c4",
	"plinth_color": "#afa89a",
	"trim_color": "#e9e1d1",
	"roof_color": "#6a665f",
	"court_color": "#bdb6a8",
	"opening_color": "#2b3640",
	"iron_color": "#1e2126",
	"grass_color": "#5d8a47",
	"water_color": "#4f8796",
}

## Medidas reales (OSM) en coordenadas locales.
const HALF_W := 51.56
const HALF_D := 56.04
const H := 11.6            # cornisa principal (2 pisos)
const H_IMPOST := 5.6
const PAV_H := 15.2        # cuerpo central de 3 pisos
## Patios: [x0, x1, z0, z1].
const PATIOS := {
	"canones": [-13.7, 13.7, 11.2, 39.6],
	"naranjos": [-35.5, 35.5, -37.4, 2.15],
	"camelias": [26.6, 39.7, 23.7, 33.5],
	"canelos": [-39.7, -26.6, 23.7, 33.5],
}
const BAY := 5.5


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "PalacioLaMoneda"
	var m := BK.Mesher.new()
	var mats := {
		"wall": LP.mat(LP.col(p.wall_color), 0.04, 1.8),
		"plinth": LP.mat(LP.col(p.plinth_color), 0.05, 1.3),
		"trim": LP.mat(LP.col(p.trim_color), 0.03, 1.8),
		"roof": LP.mat(LP.col(p.roof_color), 0.05, 2.4),
		"court": LP.mat(LP.col(p.court_color), 0.06, 1.4),
		"opening": BK.glass_material(LP.col(p.opening_color), 0.3, 0.3),
		"iron": LP.mat(LP.col(p.iron_color), 0.03, 0.8),
		"grass": LP.mat(LP.col(p.grass_color), 0.1, 0.9),
		"water": BK.glass_material(LP.col(p.water_color), 0.2, 0.08),
	}

	_masses(m, mats)
	_patio_details(m, mats)

	# Fachadas exteriores. Cada lado: origen, dirección, normal exterior, largo.
	var nw := Vector2(-HALF_W, HALF_D)
	var ne := Vector2(HALF_W, HALF_D)
	var sw := Vector2(-HALF_W, -HALF_D)
	var se := Vector2(HALF_W, -HALF_D)
	# Norte y sur envuelven las esquinas; este y oeste quedan entre ellas.
	_facade(m, mats, nw, Vector2.RIGHT, Vector2(0, 1), HALF_W * 2.0, true, 12.0)
	_facade(m, mats, se, Vector2.LEFT, Vector2(0, -1), HALF_W * 2.0, true, 12.0)
	_facade(m, mats, ne, Vector2(0, -1), Vector2.RIGHT, HALF_D * 2.0, false, 0.0)
	_facade(m, mats, sw, Vector2(0, 1), Vector2.LEFT, HALF_D * 2.0, false, 0.0)

	_pavilion(m, mats, root, true)
	_pavilion(m, mats, root, false)
	_morande_80(m, mats, root)

	m.commit(root, "Palacio")

	# Colisiones simplificadas por ala.
	LP.solid_box(root, Vector3(HALF_W * 2.0, H, HALF_D - 39.6), Vector3(0, H * 0.5, (HALF_D + 39.6) * 0.5))
	LP.solid_box(root, Vector3(HALF_W * 2.0, H, HALF_D - 37.4), Vector3(0, H * 0.5, -(HALF_D + 37.4) * 0.5))
	LP.solid_box(root, Vector3(HALF_W * 2.0, H, 11.2 - 2.15), Vector3(0, H * 0.5, (11.2 + 2.15) * 0.5))
	for s in [-1.0, 1.0]:
		LP.solid_box(root, Vector3(HALF_W - 13.7, H, 39.6 - 11.2), Vector3(s * (HALF_W + 13.7) * 0.5, H * 0.5, (39.6 + 11.2) * 0.5))
		LP.solid_box(root, Vector3(HALF_W - 35.5, H, 37.4 + 2.15), Vector3(s * (HALF_W + 35.5) * 0.5, H * 0.5, (2.15 - 37.4) * 0.5))
		LP.solid_box(root, Vector3(24.0, PAV_H, 1.6), Vector3(0, PAV_H * 0.5, s * (HALF_D + 0.8)))
	return root


## Volúmenes: muros exteriores, muros de patio, techos por celdas y suelos de patio.
static func _masses(m: BK.Mesher, mats: Dictionary) -> void:
	var outer := PackedVector2Array([Vector2(-HALF_W, -HALF_D), Vector2(HALF_W, -HALF_D), Vector2(HALF_W, HALF_D), Vector2(-HALF_W, HALF_D)])
	if BK.signed_area(outer) < 0.0:
		outer.reverse()
	m.walls(mats.wall, outer, 0.0, H)
	var xs := [-HALF_W, HALF_W]
	var zs := [-HALF_D, HALF_D]
	for k in PATIOS:
		var r: Array = PATIOS[k]
		var poly := PackedVector2Array([Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])])
		if BK.signed_area(poly) < 0.0:
			poly.reverse()
		m.walls(mats.wall, poly, 0.0, H, true)
		xs.append_array([r[0], r[1]])
		zs.append_array([r[2], r[3]])
	xs.sort()
	zs.sort()
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var x0: float = xs[i]
			var x1: float = xs[i + 1]
			var z0: float = zs[j]
			var z1: float = zs[j + 1]
			if x1 - x0 < 0.01 or z1 - z0 < 0.01:
				continue
			var c := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
			var cell := PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])
			if BK.signed_area(cell) < 0.0:
				cell.reverse()
			if _patio_at(c).is_empty():
				m.cap(mats.roof, cell, H - 0.05, true)
			else:
				m.cap(mats.court, cell, 0.02, true)


static func _patio_at(c: Vector2) -> String:
	for k in PATIOS:
		var r: Array = PATIOS[k]
		if c.x > float(r[0]) and c.x < float(r[1]) and c.y > float(r[2]) and c.y < float(r[3]):
			return k
	return ""


## Ventanas de patio, cornisa interior, Pila de Meléndez y jardines del
## Patio de los Naranjos (los naranjos y palmas los pone VegetationSystem).
static func _patio_details(m: BK.Mesher, mats: Dictionary) -> void:
	for k in PATIOS:
		var r: Array = PATIOS[k]
		var poly := PackedVector2Array([Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])])
		if BK.signed_area(poly) < 0.0:
			poly.reverse()
		for i in 4:
			var a := poly[i]
			var b := poly[(i + 1) % 4]
			var L := a.distance_to(b)
			var dir := (b - a) / L
			var into := -BK.edge_out(a, b)
			# Cornisa interior.
			m.facade_box(mats.trim, a, dir, into, 0.0, L, H - 0.6, H, 0.0, 0.3)
			var nb := maxi(1, int(floor(L / 4.6)))
			var bw := L / float(nb)
			for j in nb:
				var tc := (float(j) + 0.5) * bw
				m.facade_quad(mats.opening, a, dir, into, tc - 0.7, tc + 0.7, 1.2, 3.9, 0.04)
				m.facade_quad(mats.opening, a, dir, into, tc - 0.7, tc + 0.7, 6.6, 9.4, 0.04)
	# Pila de Meléndez (centro del Patio de los Naranjos, OSM way 705625081).
	var pc := Vector3(0.1, 0.0, -18.2)
	m.cylinder(mats.plinth, pc, 3.1, 3.1, 0.55, 8, false)
	m.ring(mats.plinth, pc + Vector3.UP * 0.55, 3.1, 2.75, 8)
	m.cap(mats.water, _ngon(Vector2(pc.x, pc.z), 2.75, 8), 0.45, true)
	m.cylinder(mats.trim, pc, 0.5, 0.4, 1.6, 8, true)
	m.cylinder(mats.trim, pc + Vector3.UP * 1.6, 1.1, 0.2, 0.3, 8, true)
	# Jardines de los Naranjos (OSM ways 486656835/486656836).
	for s in [-1.0, 1.0]:
		var gc := Vector2(s * 18.8, -18.4)
		var g := PackedVector2Array([gc + Vector2(-8.2, -5.8), gc + Vector2(8.2, -5.8), gc + Vector2(8.2, 5.8), gc + Vector2(-8.2, 5.8)])
		if BK.signed_area(g) < 0.0:
			g.reverse()
		m.slab(mats.plinth, mats.plinth, BK.offset_miter(g, 0.3), 0.0, 0.12)
		m.slab(mats.grass, mats.plinth, g, 0.0, 0.2)


static func _ngon(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	if BK.signed_area(out) < 0.0:
		out.reverse()
	return out


## Fachada exterior de un lado: zócalo, imposta, cornisa, balaustrada,
## pilastras y ventanas por vano (rejas abajo, balcones arriba).
## `wrap`: las bandas envuelven las esquinas (lados norte y sur).
## `gap`: semiancho del cuerpo central saliente (sin vanos ni bandas).
static func _facade(m: BK.Mesher, mats: Dictionary, a: Vector2, dir: Vector2, out: Vector2, L: float, wrap: bool, gap: float) -> void:
	var e0 := -0.62 if wrap else 0.64
	var e1 := L + 0.62 if wrap else L - 0.64
	var mid := L * 0.5
	var spans := [[e0, e1]]
	if gap > 0.0:
		spans = [[e0, mid - gap], [mid + gap, e1]]
	for s in spans:
		var t0: float = s[0]
		var t1: float = s[1]
		m.facade_box(mats.plinth, a, dir, out, t0, t1, 0.0, 1.0, 0.0, 0.32)
		m.facade_box(mats.trim, a, dir, out, t0, t1, H_IMPOST, H_IMPOST + 0.4, 0.0, 0.3)
		m.facade_box(mats.trim, a, dir, out, t0, t1, H - 0.9, H - 0.55, 0.0, 0.36)
		m.facade_box(mats.trim, a, dir, out, t0, t1, H - 0.55, H, -0.3, 0.6)
		_balustrade(m, mats, a, dir, out, maxf(t0, 0.0), minf(t1, L), H)
	# Vanos: pilastras entre ventanas.
	var nb := int(round(L / BAY))
	var bw := L / float(nb)
	for j in nb:
		var tc := (float(j) + 0.5) * bw
		if gap > 0.0 and absf(tc - mid) < gap + 0.5:
			continue
		var tp := float(j) * bw
		if j > 0 and not (gap > 0.0 and absf(tp - mid) < gap + 0.5):
			m.facade_box(mats.wall, a, dir, out, tp - 0.4, tp + 0.4, 1.0, H - 0.9, 0.0, 0.22)
		_window(m, mats, a, dir, out, tc, 1.6, 4.6, false)
		_window(m, mats, a, dir, out, tc, 6.7, 10.0, true)


## Ventana con marco saliente, vidrio, y reja (piso 1) o balcón con frontoncillo (piso 2).
static func _window(m: BK.Mesher, mats: Dictionary, a: Vector2, dir: Vector2, out: Vector2, tc: float, y0: float, y1: float, upper: bool) -> void:
	var hw := 0.95
	m.facade_box(mats.trim, a, dir, out, tc - hw - 0.25, tc + hw + 0.25, y0 - 0.2, y1 + 0.2, 0.0, 0.14)
	m.facade_quad(mats.opening, a, dir, out, tc - hw, tc + hw, y0, y1, 0.16)
	if not upper:
		# Reja de fierro forjado (barrotes verticales + travesaño).
		for k in 3:
			var tb := tc - hw * 0.5 + float(k) * hw * 0.5
			m.facade_quad(mats.iron, a, dir, out, tb - 0.04, tb + 0.04, y0, y1, 0.24)
	else:
		# Sombrerete (cornisa de ventana) y balcón con baranda de fierro.
		m.facade_box(mats.trim, a, dir, out, tc - hw - 0.45, tc + hw + 0.45, y1 + 0.2, y1 + 0.5, 0.0, 0.34)
		# Losa del balcón (canto frontal) y baranda.
		m.facade_quad(mats.trim, a, dir, out, tc - hw - 0.4, tc + hw + 0.4, y0 - 0.42, y0 - 0.2, 0.7)
		m.facade_quad(mats.iron, a, dir, out, tc - hw - 0.35, tc + hw + 0.35, y0 - 0.2, y0 + 0.75, 0.66)


## Balaustrada con pedestales y remates sobre la cornisa.
static func _balustrade(m: BK.Mesher, mats: Dictionary, a: Vector2, dir: Vector2, out: Vector2, t0: float, t1: float, y: float) -> void:
	if t1 - t0 < 1.0:
		return
	m.facade_box(mats.trim, a, dir, out, t0, t1, y, y + 0.25, -0.35, 0.18, true)
	m.facade_box(mats.wall, a, dir, out, t0, t1, y + 0.25, y + 1.0, -0.25, 0.04, true)
	m.facade_box(mats.trim, a, dir, out, t0, t1, y + 1.0, y + 1.22, -0.35, 0.16, true)
	var n := maxi(1, int(round((t1 - t0) / BAY)))
	for k in n + 1:
		var tc := clampf(t0 + float(k) * (t1 - t0) / float(n), t0 + 0.33, t1 - 0.33)
		m.facade_box(mats.trim, a, dir, out, tc - 0.3, tc + 0.3, y + 0.25, y + 1.3, -0.3, 0.24, true)
		var c2 := a + dir * tc + out * -0.03
		m.cylinder(mats.trim, Vector3(c2.x, y + 1.3, c2.y), 0.2, 0.0, 0.7, 4, false)


## Cuerpo central saliente (norte = principal, sur = Alameda).
static func _pavilion(m: BK.Mesher, mats: Dictionary, root: Node3D, north: bool) -> void:
	var s := 1.0 if north else -1.0
	var face_z := s * HALF_D
	var dir := Vector2.RIGHT if north else Vector2.LEFT
	var out := Vector2(0, s)
	var w := 24.0
	var proj := 1.6
	var top := PAV_H if north else H + 2.6
	var a := Vector2(-s * w * 0.5, face_z)
	# Cuerpo saliente (frente y costados).
	var pa := a + out * proj
	m.quad(mats.wall, Vector3(pa.x, 0, pa.y), Vector3(pa.x + dir.x * w, 0, pa.y), Vector3(pa.x + dir.x * w, top, pa.y), Vector3(pa.x, top, pa.y), Vector3(0, 0, s))
	for side in [0.0, w]:
		var b: Vector2 = a + dir * side
		var sn: Vector2 = -dir if side == 0.0 else dir
		m.quad(mats.wall, Vector3(b.x, 0, b.y), Vector3(b.x, 0, b.y + s * proj), Vector3(b.x, top, b.y + s * proj), Vector3(b.x, top, b.y), Vector3(sn.x, 0, sn.y))
	# Si el pabellón sube sobre la cornisa general, cierra su espalda sobre el techo.
	m.quad(mats.wall, Vector3(a.x, H, a.y - s * 6.0), Vector3(a.x + dir.x * w, H, a.y - s * 6.0), Vector3(a.x + dir.x * w, top, a.y - s * 6.0), Vector3(a.x, top, a.y - s * 6.0), Vector3(0, 0, -s))
	for side in [0.0, w]:
		var b: Vector2 = a + dir * side
		var sn: Vector2 = -dir if side == 0.0 else dir
		m.quad(mats.wall, Vector3(b.x, H, b.y - s * 6.0), Vector3(b.x, H, b.y), Vector3(b.x, top, b.y), Vector3(b.x, top, b.y - s * 6.0), Vector3(sn.x, 0, sn.y))
	var roof := PackedVector2Array([Vector2(pa.x, pa.y), Vector2(pa.x + dir.x * w, pa.y), Vector2(pa.x + dir.x * w, a.y - s * 6.0), Vector2(pa.x, a.y - s * 6.0)])
	if BK.signed_area(roof) < 0.0:
		roof.reverse()
	m.cap(mats.roof, roof, top - 0.05, true)

	# Zócalo, imposta, entablamento y cornisa del cuerpo central.
	m.facade_box(mats.plinth, pa, dir, out, -0.3, w + 0.3, 0.0, 1.0, 0.0, 0.34)
	m.facade_box(mats.trim, pa, dir, out, -0.3, w + 0.3, H_IMPOST, H_IMPOST + 0.4, 0.0, 0.32)
	m.facade_box(mats.trim, pa, dir, out, -0.3, w + 0.3, H - 0.9, H - 0.2, 0.0, 1.0)
	m.facade_box(mats.trim, pa, dir, out, -0.6, w + 0.6, H - 0.2, H + 0.3, -0.3, 1.3)
	m.facade_box(mats.trim, pa, dir, out, -0.4, w + 0.4, top - 0.5, top, -0.3, 0.6)
	_balustrade(m, mats, pa, dir, out, 0.0, w, top)
	# Frontón central sobre la balaustrada con medallón.
	var c := pa + dir * (w * 0.5)
	m.gable(mats.trim, Vector3(c.x, top + 1.3, c.y - s * 0.1), Vector3(9.0, 1.9, 0.7))
	m.facade_box(mats.wall, pa, dir, out, w * 0.5 - 0.9, w * 0.5 + 0.9, top + 1.45, top + 2.6, 0.32, 0.46)

	# 4 pares de columnas toscanas sobre pedestal, entre zócalo y entablamento.
	for x in [1.6, 3.0, 7.0, 8.4, 15.6, 17.0, 21.0, 22.4]:
		var cp: Vector2 = pa + dir * x + out * 0.75
		m.box(mats.plinth, Vector3(cp.x, 0.6, cp.y), Vector3(1.0, 1.2, 1.0))
		m.cylinder(mats.trim, Vector3(cp.x, 1.2, cp.y), 0.4, 0.34, H - 2.3, 8, false)
		m.box(mats.trim, Vector3(cp.x, H - 1.0, cp.y), Vector3(0.95, 0.3, 0.95))

	# Portón arqueado con reja (vano oscuro) y marco de piedra.
	var gate := Arch.build({"width": 4.6, "height": 5.4, "depth": 0.3, "material": mats.iron})
	var gp := pa + dir * (w * 0.5) + out * 0.15
	gate.position = Vector3(gp.x, 0.0, gp.y)
	gate.rotation_degrees.y = 0.0 if north else 180.0
	root.add_child(gate)
	m.facade_box(mats.plinth, pa, dir, out, w * 0.5 - 3.0, w * 0.5 - 2.3, 0.0, 5.4, 0.0, 0.32)
	m.facade_box(mats.plinth, pa, dir, out, w * 0.5 + 2.3, w * 0.5 + 3.0, 0.0, 5.4, 0.0, 0.32)
	m.facade_box(mats.trim, pa, dir, out, w * 0.5 - 3.0, w * 0.5 + 3.0, 5.4, 6.15, 0.0, 0.42)

	# Vanos laterales del cuerpo central (piso 1 con reja, piso 2 con balcón).
	for x in [5.0, 19.0]:
		_window(m, mats, pa, dir, out, x, 1.6, 4.6, false)
	for x in [5.0, 12.0, 19.0]:
		_window(m, mats, pa, dir, out, x, 6.7, 10.0, true)
	if north:
		# Tercer piso del cuerpo central: 3 ventanas con frontoncillos.
		for x in [6.0, 12.0, 18.0]:
			_window(m, mats, pa, dir, out, x, 11.9, 13.6, false)
			var gx: Vector2 = pa + dir * x
			m.gable(mats.trim, Vector3(gx.x, 13.85, gx.y + s * 0.2), Vector3(2.6, 0.6, 0.4))


## Portón histórico de Morandé 80 (fachada oriente, OSM: puerta en z local 18,1).
static func _morande_80(m: BK.Mesher, mats: Dictionary, root: Node3D) -> void:
	var a := Vector2(-HALF_W, HALF_D)
	var dir := Vector2(0, -1)
	var out := Vector2.LEFT
	var tc := HALF_D - 18.1
	m.facade_box(mats.plinth, a, dir, out, tc - 2.1, tc + 2.1, 0.0, 4.4, 0.0, 0.42)
	m.facade_box(mats.trim, a, dir, out, tc - 2.4, tc + 2.4, 4.4, 4.9, 0.0, 0.5)
	var door := Arch.build({"width": 2.4, "height": 3.9, "depth": 0.2, "material": mats.iron})
	var dp := a + dir * tc + out * 0.43
	door.position = Vector3(dp.x, 0.0, dp.y)
	door.rotation_degrees.y = -90.0
	root.add_child(door)
