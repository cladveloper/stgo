extends RefCounted
## Torreón cilíndrico de esquina con ventanas, tambor, cúpula gris pizarra y linterna (Intendencia de Santiago). Muestra: torreón de 4 m de radio y 20 m.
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
	root.name = "arch-torreon-cupula-01"
	var m := BK.Mesher.new()
	var mats := BK.classic_materials(p)
	mats["stone"] = mats.plinth
	BK.corner_tower(m, mats, PackedVector2Array(), 16.0, {"center": [0.0, 0.0], "radius": 4.0, "extra": 4.0})
	m.commit(root, "Detalle")
	return root
