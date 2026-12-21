extends RefCounted
## Muestra del material low poly facetado (shaders/lowpoly.gdshader) para preview:
## esfera, cubo y prisma con colores de la paleta. El material real se obtiene con LP.mat().

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"colors": ["#d6bd68", "#b8603a", "#4f7d2f"],
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "MaterialSample"
	LP.sphere(root, 0.6, 8, 5, Vector3(-1.4, 0.6, 0), LP.mat(LP.col(p.colors[0]), 0.07, 0.4))
	LP.box(root, Vector3(1.1, 1.1, 1.1), Vector3(0, 0.55, 0), LP.mat(LP.col(p.colors[1]), 0.07, 0.4),
			Vector3(0, 30, 0))
	LP.prism(root, Vector3(1.1, 1.2, 1.1), Vector3(1.4, 0.6, 0), LP.mat(LP.col(p.colors[2]), 0.07, 0.4))
	return root
