extends RefCounted
## Ministerio de Obras Públicas (Morandé 59, frente al costado oriente de
## La Moneda y a Plaza de la Ciudadanía). Huella real de OSM (way 48862915,
## 33,0 × 91,4 m). Edificio de 10 pisos del Barrio Cívico: fachada larga y
## rítmica sobre Morandé con basamento de piedra, acceso central con pilastras
## de doble altura y cuerpo central más alto (3 pisos sobre la cornisa)
## retranqueado de la línea de fachada.
## Pivote en el centro de la huella (rectángulo mínimo de OSM); frente hacia +Z.
## La fachada de Morandé es la arista de −X local.

const BK := preload("res://scripts/kit/building_kit.gd")
const Civic := preload("res://asset-library/buildings/bld-barrio-civico-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[15.88, 32.97], [15.81, 34.57], [0.78, 33.95], [0.6, 39.65], [1.39, 39.64], [1.39, 42.12], [1.26, 44.02], [1.02, 45.56], [-16.52, 45.7], [-16.52, -45.7], [-1.85, -45.2], [-2.06, -40.02], [-2.17, -37.41], [0.13, -37.37], [0.23, -39.97], [13.27, -39.73], [13.98, -39.72], [13.94, -28.49], [15.68, -28.48], [15.66, -20.03], [13.91, -20.03], [12.99, -20.04], [2.98, -20.04], [1.55, -20.03], [1.52, -1.26], [1.52, 1.95], [1.49, 16.57], [7.3, 16.81], [16.52, 17.21], [16.4, 19.99]],
	"levels": 10,
	"base_h": 5.4,
	"roof_boxes": false,
	"portico": {"normal": [-1.0, 0.0], "near": [-17.0, 0.0], "half": 9.0, "levels": 2, "pilasters": 6},
	"door_edges": [],
	"tower": [[-12.5, -12.0], [-1.0, -12.0], [-1.0, 12.0], [-12.5, 12.0]],
	"tower_levels": 3,
	"wall_color": "#d6d0c4",
	"trim_color": "#ddd7cb",
	"stone_color": "#ccc5b8",
	"plinth_color": "#8f8a82",
	"roof_color": "#79726a",
	"glass_color": "#2b3b49",
}


static func build(params := {}) -> Node3D:
	var p := Civic.DEFAULTS.merged(DEFAULTS, true).merged(params, true)
	var root := Node3D.new()
	root.name = "MinisterioObrasPublicas"
	var m := BK.Mesher.new()
	var mats := BK.civic_materials(p)
	var poly := BK.to_poly(p.footprint)
	var top := BK.civic_facade_building(m, mats, poly, p)
	# Cuerpo central alto retranqueado (sin basamento propio).
	var tower := BK.to_poly(p.tower)
	var tp := p.duplicate()
	tp["portico"] = {}
	tp["marquee"] = {}
	tp["party_edges"] = []
	var t_top := top + float(p.tower_levels) * float(p.floor_h) + 0.9
	BK.civic_volume(m, mats, tower, top, t_top, tp, false)
	m.commit(root, "Edificio")
	BK.solid_polygon(root, BK.simplify(poly), 0.0, top)
	return root
