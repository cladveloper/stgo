extends RefCounted
## Cruz metálica de remate (torres, frontones). Origen en la base.

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"size": 1.0,
	"color": "#3a3632",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var size: float = p.size
	var metal := LP.mat(LP.col(p.color), 0.02)
	var root := Node3D.new()
	root.name = "Cross"
	LP.box(root, Vector3(0.14, 1.6, 0.14) * size, Vector3(0, 0.8, 0) * size, metal)
	LP.box(root, Vector3(0.8, 0.13, 0.13) * size, Vector3(0, 1.15, 0) * size, metal)
	return root
