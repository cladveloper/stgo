extends RefCounted
## Torre Entel (Santiago, 1974): fuste cilíndrico de hormigón de ~78 m y cabeza de
## anillos apilados (copa con franja azul, tambor de la pantalla LED, balcones con
## baranda, banda de vidrio azul, tambores de antenas) rematada por un mástil
## reticulado. Altura total 127 m, como la real.
## Origen en el centro de la base; frente (puerta y logo) hacia +Z.

const LP := preload("res://scripts/lowpoly.gd")

## Lados de los cilindros: fuste y tambores grandes / detalles.
const SEG := 16
const SEG_SMALL := 6

const DEFAULTS := {
	"radius_scale": 0.78,
	"concrete_color": "#a8a194",
	"trim_color": "#d8d4c8",
	"rail_color": "#ecebe6",
	"band_color": "#2f63ad",
	"glass_color": "#3a5f8f",
	"drum_color": "#2b2e35",
	"screen_color": "#1f5ccc",
	"logo_text": "e)",
	"logo_color": "#ffffff",
	"mast_color": "#8f9298",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := _build(p)
	_scale_radial(root, float(p.radius_scale))
	return root


## Ajusta el ancho de toda la torre a su huella OSM (way 462866500: Ø 16,6 m)
## sin tocar las alturas: escala X/Z de posiciones, mallas y colisiones.
static func _scale_radial(root: Node3D, s: float) -> void:
	if is_equal_approx(s, 1.0):
		return
	for c in root.get_children():
		var n3 := c as Node3D
		if n3 == null:
			continue
		n3.position = Vector3(n3.position.x * s, n3.position.y, n3.position.z * s)
		if c is StaticBody3D:
			# La torre es cilíndrica: cada caja de colisión pasa a un cilindro
			# inscrito, para no sobresalir de la malla visible en las esquinas.
			for cs in c.get_children():
				if cs is CollisionShape3D and cs.shape is BoxShape3D:
					var bs: BoxShape3D = cs.shape
					var cyl := CylinderShape3D.new()
					cyl.radius = minf(bs.size.x, bs.size.z) * 0.5 * s
					cyl.height = bs.size.y
					cs.shape = cyl
		elif c is MeshInstance3D:
			n3.transform = Transform3D(Basis.from_scale(Vector3(s, 1.0, s)) * n3.transform.basis, n3.position)


static func _build(p: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "EntelTower"

	var concrete := LP.mat(LP.col(p.concrete_color))
	var trim := LP.mat(LP.col(p.trim_color))
	var rail := LP.mat(LP.col(p.rail_color), 0.04)
	var band := LP.mat(LP.col(p.band_color), 0.04)
	var glass := LP.mat(LP.col(p.glass_color), 0.03)
	var dark := LP.mat(LP.col(p.drum_color), 0.04)
	var mast := LP.mat(LP.col(p.mast_color), 0.04)
	var opening := LP.mat(Color("2f3b42"), 0.04)
	var screen := _emissive(LP.col(p.screen_color), 0.55)
	var beacon := _emissive(Color("e0242a"), 2.0)

	# Basamento y acceso.
	_drum(root, 7.8, 8.1, 0.0, 0.6, trim)
	LP.solid_box(root, Vector3(15.6, 0.6, 15.6), Vector3(0, 0.3, 0))
	LP.box(root, Vector3(3.2, 3.4, 0.4), Vector3(0, 2.3, 5.15), opening)
	LP.box(root, Vector3(4.6, 0.3, 2.2), Vector3(0, 4.15, 5.9), trim)

	# Fuste de hormigón (leve ahusamiento) con colisión simple.
	_drum(root, 5.1, 5.3, 0.6, 71.4, concrete)
	LP.solid_box(root, Vector3(10.0, 71.4, 10.0), Vector3(0, 36.3, 0))

	# Copa: cono invertido, anillo claro con franja azul.
	_drum(root, 10.0, 5.1, 72.0, 5.0, trim)
	_drum(root, 10.0, 10.0, 77.0, 2.6, trim)
	_drum(root, 10.08, 10.08, 77.9, 0.7, band)
	_dishes(root, 10.2, 79.6, 6, 1.1, rail)

	# Tambor oscuro con la pantalla LED y el logo.
	_drum(root, 8.5, 8.5, 79.6, 10.6, dark)
	_drum(root, 8.58, 8.58, 80.4, 7.0, screen)
	for s in [1, -1]:
		var l := Label3D.new()
		l.name = "Logo" if s > 0 else "LogoBack"
		l.text = String(p.logo_text)
		l.font_size = 96
		l.pixel_size = 6.0 / 96.0 * 1.35
		l.modulate = LP.col(p.logo_color)
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.position = Vector3(0, 83.9, 8.66 * s)
		l.rotation_degrees.y = 0.0 if s > 0 else 180.0
		root.add_child(l)

	# Primer balcón, banda de vidrio azul, segundo balcón.
	_balcony(root, 10.6, 90.2, trim, rail)
	_drum(root, 9.0, 9.0, 90.7, 6.8, glass)
	_balcony(root, 10.4, 97.5, trim, rail)
	_dishes(root, 10.0, 99.0, 8, 1.0, rail)

	# Tambor de antenas claro con ventanas, tercer balcón y tambor superior.
	_drum(root, 8.0, 8.0, 98.0, 8.4, trim)
	_drum(root, 8.06, 8.06, 100.6, 1.4, opening)
	_balcony(root, 9.0, 106.4, trim, rail)
	_drum(root, 5.8, 5.8, 106.9, 6.6, trim)
	_dishes(root, 6.0, 110.0, 6, 0.8, rail)
	_drum(root, 2.6, 5.8, 113.5, 1.6, concrete)

	# Mástil reticulado (pirámide de 4 lados con travesaños) y antena final.
	LP.cylinder(root, 0.5, 1.5, 10.0, 4, Vector3(0, 120.1, 0), mast, Vector3(0, 45, 0))
	for i in 3:
		var y := 117.0 + i * 3.0
		var w := 3.4 - i * 0.7
		LP.box(root, Vector3(w, 0.18, 0.18), Vector3(0, y, 0), rail, Vector3(0, 45 * (i % 2), 0))
	LP.cylinder(root, 0.12, 0.22, 2.4, SEG_SMALL, Vector3(0, 126.3, 0), rail)
	LP.sphere(root, 0.3, SEG_SMALL, 3, Vector3(0, 127.5, 0), beacon)
	return root


## Cilindro de `height` m que arranca en y = `y0`.
static func _drum(parent: Node3D, r_top: float, r_bottom: float, y0: float, height: float,
		material: Material) -> void:
	LP.cylinder(parent, r_top, r_bottom, height, SEG, Vector3(0, y0 + height * 0.5, 0), material)


## Losa de balcón con baranda: pasamanos y postes.
static func _balcony(parent: Node3D, radius: float, y: float, slab: Material, rail: Material) -> void:
	_drum(parent, radius, radius - 0.3, y, 0.5, slab)
	_drum(parent, radius - 0.1, radius - 0.1, y + 1.5, 0.12, rail)
	for i in SEG:
		var a := TAU * (i + 0.5) / SEG
		LP.box(parent, Vector3(0.12, 1.0, 0.12),
				Vector3(sin(a) * (radius - 0.1), y + 1.0, cos(a) * (radius - 0.1)), rail)


## Antenas parabólicas: discos inclinados hacia afuera, repartidos en el anillo.
static func _dishes(parent: Node3D, radius: float, y: float, count: int, size: float,
		material: Material) -> void:
	for i in count:
		var a := TAU * (i + 0.25) / count
		LP.cylinder(parent, size, size * 0.55, 0.35, SEG_SMALL,
				Vector3(sin(a) * radius, y + size, cos(a) * radius), material,
				Vector3(80, rad_to_deg(a), 0))


static func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.6
	return m
