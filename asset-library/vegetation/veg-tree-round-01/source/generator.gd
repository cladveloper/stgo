extends RefCounted
## Árbol de copa redonda (plátano oriental estilizado). Origen en la base del tronco.
## `scale` escala solo lo visual; la colisión del tronco es fija.

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"scale": 1.0,
	"leaf_color": "#4f7d2f",
	"leaf_dark_color": "#3f6a26",
	"trunk_color": "#6e5236",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "RoundTree"
	var t := Node3D.new()
	t.scale = Vector3.ONE * float(p.scale)
	root.add_child(t)
	LP.cylinder(t, 0.18, 0.28, 3.0, 5, Vector3(0, 1.5, 0), LP.mat(LP.col(p.trunk_color), 0.05, 0.6))
	LP.sphere(t, 2.2, 7, 4, Vector3(0, 4.4, 0), LP.mat(LP.col(p.leaf_color), 0.12, 1.0), Vector3(1, 0.9, 1))
	LP.sphere(t, 1.4, 6, 3, Vector3(0.9, 5.4, 0.4), LP.mat(LP.col(p.leaf_dark_color), 0.12, 1.0))
	LP.solid_box(root, Vector3(0.6, 3, 0.6), Vector3(0, 1.5, 0))
	return root
