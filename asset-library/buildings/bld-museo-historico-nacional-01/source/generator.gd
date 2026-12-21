extends RefCounted
## Museo Histórico Nacional, ex Palacio de la Real Audiencia (Plaza de Armas 951,
## centro del frente norte). Huella OSM relation 10074053 (40,5 × 43,2 m, 2 pisos,
## 11 m). Neoclásico blanco-crema con arcada en el piso 1 hacia la plaza (sur,
## +Z local), balcones con rejas negras y su Torre del Reloj central: base
## cuadrada, esfera blanca del reloj mirando a la plaza y cupulín cobre verdoso.
## Pivote en el centro del rectángulo mínimo OSM; frente hacia +Z.

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")
const Patrimonial := preload("res://asset-library/buildings/bld-edificio-patrimonial-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-19.73, 7.65], [-20.26, 7.66], [-20.12, -14.23], [-19.59, -14.22], [-19.57, -19.13], [8.15, -19.42], [9.43, -19.43], [9.41, -21.54], [17.03, -21.62], [17.05, -18.84], [17.14, -11.17], [20.26, -11.2], [20.26, -6.42], [20.26, 2.73], [19.37, 2.72], [19.37, 4.34], [18.99, 4.34], [18.98, 13.15], [17.89, 13.15], [17.89, 20.18], [14.63, 20.2], [14.64, 20.41], [14.31, 20.41], [14.31, 20.62], [13.45, 20.63], [13.45, 20.42], [13.15, 20.41], [13.15, 20.21], [9.09, 20.24], [9.09, 20.46], [8.5, 20.46], [8.5, 20.25], [7.18, 20.26], [7.18, 20.69], [6.84, 20.7], [6.83, 21.03], [6.4, 21.03], [6.4, 21.55], [4.01, 21.57], [3.99, 21.05], [3.56, 21.06], [3.56, 20.72], [3.2, 20.72], [3.2, 20.29], [0.78, 20.31], [0.78, 20.74], [0.43, 20.74], [0.43, 21.08], [-0.0, 21.08], [-0.0, 21.6], [-2.4, 21.62], [-2.4, 21.1], [-2.84, 21.11], [-2.85, 20.77], [-3.2, 20.77], [-3.2, 20.35], [-4.51, 20.36], [-4.5, 20.57], [-5.1, 20.57], [-5.1, 20.36], [-8.96, 20.39], [-8.96, 20.61], [-9.3, 20.61], [-9.3, 20.82], [-10.24, 20.83], [-10.24, 20.62], [-10.52, 20.62], [-10.53, 20.41], [-13.9, 20.43], [-13.89, 20.64], [-14.17, 20.64], [-14.16, 20.86], [-15.07, 20.87], [-15.08, 20.66], [-15.36, 20.66], [-15.36, 20.44], [-18.72, 20.47], [-18.72, 20.68], [-19.07, 20.68], [-19.06, 20.9], [-19.81, 20.91], [-19.81, 20.34]],
	"levels": 2,
	"floor_h": 5.4,
	"bay": 4.4,
	"arcade_normals": [[0.0, 1.0]],
	"arcade_depth": 4.0,
	"wall_color": "#e2dccf",
	"trim_color": "#ece6da",
	"plinth_color": "#96928a",
	"dome_color": "#73857d",
	"clock_color": "#f3efe4",
}


static func build(params := {}) -> Node3D:
	var p := Patrimonial.DEFAULTS.merged(Patrimonial.PALETTES[0], true).merged(DEFAULTS, true).merged(params, true)
	var root := Node3D.new()
	root.name = "MuseoHistoricoNacional"
	var m := BK.Mesher.new()
	var mats := BK.classic_materials(p)
	var poly := BK.to_poly(p.footprint)
	var H := BK.classic_building(m, mats, poly, p)
	_clock_tower(m, mats, poly, H, p)
	m.commit(root, "Edificio")
	BK.solid_polygon(root, BK.simplify(poly) if bool(p.get("simplify", true)) else poly, 0.0, H)
	return root


## Torre del Reloj sobre el centro de la fachada sur (hacia la plaza).
static func _clock_tower(m: BK.Mesher, mats: Dictionary, poly: PackedVector2Array, H: float, p: Dictionary) -> void:
	var zmax := -1e9
	for q in poly:
		zmax = maxf(zmax, q.y)
	var c := Vector3(0.0, H, zmax - 4.2)
	var dome := LP.mat(LP.col(p.dome_color), 0.05, 1.0)
	var clock := LP.mat(LP.col(p.clock_color), 0.02, 1.0)
	m.box(mats.wall, c + Vector3.UP * 3.0, Vector3(6.0, 6.0, 6.0))
	m.box(mats.trim, c + Vector3.UP * 6.2, Vector3(6.8, 0.5, 6.8))
	m.box(mats.wall, c + Vector3.UP * 8.2, Vector3(4.8, 3.6, 4.8))
	m.box(mats.trim, c + Vector3.UP * 10.2, Vector3(5.4, 0.4, 5.4))
	for k in 4:
		var ang := float(k) * PI * 0.5
		var d := Vector3(sin(ang), 0, cos(ang))
		var cp := c + Vector3.UP * 3.4 + d * 3.04
		# Esfera del reloj: aro negro, disco blanco grande y agujas negras.
		var bs := Basis(Vector3.UP.cross(d).normalized(), Vector3.UP, d)
		for i in 16:
			var a0 := TAU * float(i) / 16.0
			var a1 := TAU * float(i + 1) / 16.0
			var o0 := cp + (bs.x * cos(a0) + bs.y * sin(a0)) * 2.45
			var o1 := cp + (bs.x * cos(a1) + bs.y * sin(a1)) * 2.45
			var v0 := cp + d * 0.03 + (bs.x * cos(a0) + bs.y * sin(a0)) * 2.15
			var v1 := cp + d * 0.03 + (bs.x * cos(a1) + bs.y * sin(a1)) * 2.15
			m.tri(mats.iron, cp, o0, o1, d)
			m.tri(clock, cp + d * 0.03, v0, v1, d)
		m.obox(mats.iron, cp + d * 0.08 + bs.y * 0.7, bs.x, bs.y, bs.z, Vector3(0.18, 1.4, 0.05))
		m.obox(mats.iron, cp + d * 0.08 + bs.x * 0.5, bs.x, bs.y, bs.z, Vector3(1.0, 0.16, 0.05))
		m.facade_quad(mats.glass, Vector2(c.x, c.z) + Vector2(d.x, d.z) * 2.4 - Vector2(bs.x.x, bs.x.z) * 0.8, Vector2(bs.x.x, bs.x.z), Vector2(d.x, d.z), 0.0, 1.6, H + 7.0, H + 9.6, 0.02)
	m.cylinder(mats.trim, c + Vector3.UP * 10.4, 2.0, 2.0, 1.2, 8, false)
	m.dome(dome, c + Vector3.UP * 11.6, 2.2, 8, 3, 1.25)
	m.cylinder(dome, c + Vector3.UP * 14.2, 0.35, 0.0, 1.6, 6, false)
