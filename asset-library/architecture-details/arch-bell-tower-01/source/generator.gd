extends RefCounted
## Torre campanario colonial: cuerpo, campanario con arcos en 4 lados, tambor,
## cúpula, linterna y cruz. Origen en el centro de la base; frente hacia +Z.

const LP := preload("res://scripts/lowpoly.gd")
const Arch := preload("res://asset-library/architecture-details/arch-arched-opening-01/source/generator.gd")
const Cross := preload("res://asset-library/architecture-details/arch-cross-01/source/generator.gd")

const DEFAULTS := {
	"wall_color": "#d6bd68",
	"trim_color": "#e4d08a",
	"dome_color": "#4b4842",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var wall := LP.mat(LP.col(p.wall_color))
	var light := LP.mat(LP.col(p.trim_color))
	var opening := LP.mat(Color("2f3b42"), 0.04)
	var dome := LP.mat(LP.col(p.dome_color), 0.1)

	var t := Node3D.new()
	t.name = "BellTower"

	# Cuerpo.
	LP.box(t, Vector3(4.5, 16, 5), Vector3(0, 8, 0), wall)
	LP.solid_box(t, Vector3(4.5, 16, 5), Vector3(0, 8, 0))
	LP.box(t, Vector3(4.8, 0.35, 5.3), Vector3(0, 7.0, 0), light)
	LP.box(t, Vector3(5.2, 0.6, 5.7), Vector3(0, 16.3, 0), light)
	LP.box(t, Vector3(4.9, 0.8, 5.4), Vector3(0, 0.4, 0), light)
	_place(t, Arch.build({"width": 1.2, "height": 2.8, "material": opening}), Vector3(0, 9.4, 2.5), 0)
	LP.box(t, Vector3(0.7, 1.2, 0.25), Vector3(0, 4.0, 2.5), opening)

	# Campanario con arcos en los cuatro lados.
	LP.box(t, Vector3(3.8, 4.6, 4.2), Vector3(0, 18.9, 0), wall)
	for side in [[Vector3(0, 0, 2.1), 0], [Vector3(0, 0, -2.1), 180],
			[Vector3(1.9, 0, 0), 90], [Vector3(-1.9, 0, 0), -90]]:
		_place(t, Arch.build({"width": 1.3, "height": 2.9, "material": opening}),
				side[0] + Vector3(0, 17.4, 0), side[1])
	LP.box(t, Vector3(4.4, 0.5, 4.8), Vector3(0, 21.45, 0), light)

	# Tambor, cúpula, linterna y cruz.
	LP.cylinder(t, 1.8, 1.9, 0.8, 8, Vector3(0, 22.1, 0), light)
	LP.sphere(t, 1.9, 8, 4, Vector3(0, 22.5, 0), dome, Vector3.ONE, true)
	LP.cylinder(t, 0.3, 0.4, 0.9, 6, Vector3(0, 24.7, 0), dome)
	LP.sphere(t, 0.28, 6, 3, Vector3(0, 25.25, 0), dome)
	_place(t, Cross.build({"size": 0.9}), Vector3(0, 25.4, 0), 0)
	return t


static func _place(parent: Node3D, node: Node3D, pos: Vector3, rot_y: float) -> void:
	node.position = pos
	node.rotation_degrees.y = rot_y
	parent.add_child(node)
