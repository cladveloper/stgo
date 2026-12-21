extends RefCounted
## Edificio con galería de arcos (portal) abierta hacia el frente (+Z).
## Origen aproximadamente en el centro de la base.

const LP := preload("res://scripts/lowpoly.gd")
const Arch := preload("res://asset-library/architecture-details/arch-arched-opening-01/source/generator.gd")

const DEFAULTS := {
	"length": 28.0,
	"wall_color": "#e9dcbc",
	"roof_color": "#b8603a",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var length: float = p.length
	var root := Node3D.new()
	root.name = "ArcadeGallery"
	# Geometría modelada con la galería hacia -X; se gira para que mire a +Z.
	var a := Node3D.new()
	a.rotation_degrees.y = 90
	root.add_child(a)
	var wall := LP.mat(LP.col(p.wall_color))
	var dark := LP.mat(Color("8a5a3a"), 0.05)
	LP.box(a, Vector3(8, 6, length), Vector3(1, 3, 0), wall)
	LP.prism(a, Vector3(11, 2.6, length + 1), Vector3(-0.5, 7.3, 0), LP.mat(LP.col(p.roof_color)))
	LP.box(a, Vector3(3, 0.5, length), Vector3(-4.5, 5.75, 0), wall)
	var n := int(length / 2.8)
	for i in n + 1:
		var z := -length * 0.5 + i * (length / n)
		LP.box(a, Vector3(0.6, 5.5, 0.6), Vector3(-5.7, 2.75, z), wall)
		LP.solid_box(a, Vector3(0.6, 5.5, 0.6), Vector3(-5.7, 2.75, z))
		if i < n:
			var arch := Arch.build({"width": 1.6, "height": 3.6, "material": dark})
			arch.position = Vector3(-3.0, 0.4, z + length / n * 0.5)
			arch.rotation_degrees.y = -90
			a.add_child(arch)
	LP.solid_box(a, Vector3(8, 6, length), Vector3(1, 3, 0))
	return root
