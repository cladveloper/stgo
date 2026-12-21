extends RefCounted
## Edificio Plaza de Armas (Catedral con Bandera, detrás de la Catedral): torre
## moderna de 21 pisos (58,8 m en OSM, relation 10250108; 27,7 × 30,7 m) con muro
## cortina gris-petróleo (#34444f, metallic 0,4: con la luz azul del juego el #2d4559 metálico se leía azul eléctrico) y grilla estructural real: losas por piso,
## montantes cada 1,6 m, podio comercial de piedra de 2 pisos y remate
## escalonado. Pivote en el centro del rectángulo mínimo OSM; frente hacia +Z.

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")

const DEFAULTS := {
	"footprint": [[13.14, -15.33], [13.14, -14.7], [13.72, -14.69], [13.85, -5.6], [13.34, -5.11], [13.36, 10.43], [8.99, 14.93], [-13.85, 15.33], [-13.59, -11.33], [-6.3, -10.99], [-6.31, -15.33]],
	"levels": 21,
	"floor_h": 2.6,
	"podium_levels": 2,
	"podium_h": 4.2,
	"glass_color": "#34444f",
	"trim_color": "#c9c6bf",
	"stone_color": "#b9b3a7",
	"roof_color": "#6f6963",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "TorrePlazaDeArmas"
	var m := BK.Mesher.new()
	var mats := {
		"glass": BK.glass_material(LP.col(p.glass_color), 0.4, 0.28),
		"trim": LP.mat(LP.col(p.trim_color), 0.03, 1.6),
		"stone": LP.mat(LP.col(p.stone_color), 0.05, 1.3),
		"roof": LP.mat(LP.col(p.roof_color), 0.04, 2.2),
		"wall": LP.mat(LP.col(p.stone_color), 0.04, 1.6),
	}
	var poly := BK.to_poly(p.footprint)
	var h := BK.curtain_wall_building(m, mats, poly, p)
	m.commit(root, "Torre")
	BK.solid_polygon(root, BK.simplify(poly) if bool(p.get("simplify", true)) else poly, 0.0, h)
	return root
