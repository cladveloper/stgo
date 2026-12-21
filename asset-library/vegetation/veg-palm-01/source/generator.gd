extends RefCounted
## Palmera chilena estilizada: tronco segmentado levemente inclinado y 14 hojas
## en prisma. Origen en la base del tronco.

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"trunk_color": "#7a5c3c",
	"leaf_color": "#4e8a30",
	"leaf_dark_color": "#2f6524",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "Palm"
	var trunk := LP.mat(LP.col(p.trunk_color), 0.08, 0.5)
	var segments := 8
	var top := Vector3.ZERO
	for i in segments:
		var h := 1.45
		var r := 0.42 - i * 0.025
		var lean := Vector3(0.06 * i, 0, 0.02 * i)
		LP.cylinder(root, r - 0.04, r, h, 6, top + lean + Vector3(0, h * 0.5, 0), trunk)
		top += Vector3(0, h * 0.98, 0)
	top += Vector3(0.06 * segments, 0, 0.02 * segments)

	var greens := [LP.mat(LP.col(p.leaf_color), 0.1, 0.7), LP.mat(LP.col(p.leaf_dark_color), 0.1, 0.7)]
	for i in 14:
		var pivot := Node3D.new()
		pivot.position = top
		pivot.rotation_degrees = Vector3(-15.0 - (i % 3) * 14.0, i * (360.0 / 14.0), 0)
		root.add_child(pivot)
		LP.prism(pivot, Vector3(0.9, 0.22, 4.2), Vector3(0, 0, -2.1), greens[i % 2])
	LP.solid_box(root, Vector3(0.8, 6, 0.8), Vector3(0, 3, 0))
	return root
