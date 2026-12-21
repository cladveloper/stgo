extends RefCounted
## Mansarda: faldones inclinados desde la cornisa con lucarnas (ventana + frontón) cada dos vanos y tapa superior. Muestra sobre un bloque de 16 × 10 m.
## La geometría vive en scripts/kit/building_kit.gd (BK); los edificios la usan
## directamente con su propio Mesher. Pivote en el centro de la base; frente +Z.

const BK := preload("res://scripts/kit/building_kit.gd")

const DEFAULTS := {
	"bay": 4.0,
	"wall_color": "#ddd4c3",
	"trim_color": "#ede7da",
	"plinth_color": "#96928a",
	"roof_color": "#646b66",
	"stone_color": "#d2c8b5",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "arch-mansarda-lucarnas-01"
	var m := BK.Mesher.new()
	var mats := BK.classic_materials(p)
	mats["stone"] = mats.plinth
	var poly := BK.to_poly([[-8, -5], [8, -5], [8, 5], [-8, 5]])
	m.walls(mats.wall, poly, 0.0, 4.0)
	BK.mansard(m, mats, poly, 4.0, 3.2, {"bay": float(p.bay), "party_edges": []})
	m.commit(root, "Detalle")
	return root
