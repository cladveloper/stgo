extends RefCounted
## Balaustrada neoclásica: base, balaustres (panel), pasamanos, pedestales cada vano y remates piramidales. Muestra de 12 m sobre una cornisa a 0 m.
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
	root.name = "arch-balaustrada-01"
	var m := BK.Mesher.new()
	var mats := BK.classic_materials(p)
	mats["stone"] = mats.plinth
	m.facade_box(mats.trim, Vector2(-6, 0), Vector2.RIGHT, Vector2(0, 1), 0.0, 12.0, 0.0, 0.5, -0.3, 0.6, true)
	BK.balustrade(m, mats, Vector2(-6, 0), Vector2.RIGHT, Vector2(0, 1), 0.0, 12.0, 0.5, float(p.bay))
	m.commit(root, "Detalle")
	return root
