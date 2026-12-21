extends RefCounted
## Jardinera de pasto rectangular, baja. Origen en el centro de la base.

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"size": [9.0, 0.12, 6.0],
	"color": "#6e9038",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var size := LP.v3(p.size)
	var root := Node3D.new()
	root.name = "GrassPatch"
	LP.box(root, size, Vector3(0, size.y * 0.5, 0), LP.mat(LP.col(p.color), 0.1, 1.4))
	return root
