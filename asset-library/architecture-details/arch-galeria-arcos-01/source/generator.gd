extends RefCounted
## Galería (portal) de piso 1: pilares con basa, arcos con enjuta y clave, fondo de vitrinas retranqueado y cielo. Muestra de 15 m, 5 m de fondo, 3,6 m de alto.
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
	root.name = "arch-galeria-arcos-01"
	var m := BK.Mesher.new()
	var mats := BK.classic_materials(p)
	mats["stone"] = mats.plinth
	var poly := PackedVector2Array([Vector2(-7.5, -2.5), Vector2(7.5, -2.5), Vector2(7.5, 2.5), Vector2(-7.5, 2.5)])
	m.walls(mats.wall, BK.to_poly(Array(poly)), 3.6, 6.0)
	m.cap(mats.roof, BK.to_poly(Array(poly)), 6.0, true)
	BK.classic_arcade(m, mats, Vector2(-7.5, 2.5), Vector2.RIGHT, Vector2(0, 1), 15.0, 3.6, 5.0, float(p.bay))
	m.commit(root, "Detalle")
	return root
