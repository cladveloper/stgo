extends RefCounted
## Banca de plaza simple (bloque de ladrillo). Origen en el centro de la base.

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"size": [2.4, 0.5, 0.8],
	"color": "#c06a34",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var size := LP.v3(p.size)
	var root := Node3D.new()
	root.name = "Bench"
	LP.box(root, size, Vector3(0, size.y * 0.5, 0), LP.mat(LP.col(p.color), 0.05, 0.8))
	LP.solid_box(root, size, Vector3(0, size.y * 0.5, 0))
	return root
