extends RefCounted
## Ventana clásica: marco saliente, vidrio, sombrerete, balcón con baranda de fierro (o reja en el piso 1). Muestra: muro de 4 m con ventana de piso 1 y de piso 2.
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
	root.name = "arch-ventana-clasica-01"
	var m := BK.Mesher.new()
	var mats := BK.classic_materials(p)
	mats["stone"] = mats.plinth
	m.facade_box(mats.wall, Vector2(-2, -0.4), Vector2.RIGHT, Vector2(0, 1), 0.0, 4.0, 0.0, 9.0, 0.0, 0.4)
	BK.classic_window(m, mats, Vector2(-2, 0), Vector2.RIGHT, Vector2(0, 1), 2.0, 1.3, 3.6, 0.85, false, true)
	BK.classic_window(m, mats, Vector2(-2, 0), Vector2.RIGHT, Vector2(0, 1), 2.0, 5.6, 7.9, 0.85, true, false)
	m.commit(root, "Detalle")
	return root
