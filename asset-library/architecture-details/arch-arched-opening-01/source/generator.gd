extends RefCounted
## Vano con arco de medio punto (puertas, ventanas, arcos de campanario).
## Origen en el centro inferior del vano; el vano mira hacia ±Z (centrado en z = 0).

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"width": 1.4,
	"height": 3.6,
	"depth": 0.25,
	"color": "#2f3b42",
}


## params: width, height, depth, color, o "material" (Material) para compartir uno existente.
static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var material: Material = p.get("material", LP.mat(LP.col(p.color), 0.04))
	var root := Node3D.new()
	root.name = "ArchedOpening"
	var width: float = p.width
	var rect_h: float = p.height - width * 0.5
	LP.box(root, Vector3(width, rect_h, p.depth), Vector3(0, rect_h * 0.5, 0), material)
	LP.cylinder(root, width * 0.5, width * 0.5, p.depth, 10, Vector3(0, rect_h, 0), material,
			Vector3(90, 0, 0))
	return root
