extends RefCounted
## Iglesia colonial de plaza (inspirada en las iglesias del centro de Santiago):
## nave con techo a dos aguas, fachada con pilastras, frontón con óculo, tres
## puertas con arco, escalinata y dos torres campanario.
## Origen en el centro de la planta; fachada hacia +Z (la fachada queda en z = +13).

const LP := preload("res://scripts/lowpoly.gd")
const Arch := preload("res://asset-library/architecture-details/arch-arched-opening-01/source/generator.gd")
const Cross := preload("res://asset-library/architecture-details/arch-cross-01/source/generator.gd")
const BellTower := preload("res://asset-library/architecture-details/arch-bell-tower-01/source/generator.gd")

## Distancia de la fachada al centro de la planta (la nave mide 30 m + 4 m de escalinata).
const FACADE_Z := 13.0

const DEFAULTS := {
	"wall_color": "#d6bd68",
	"trim_color": "#e4d08a",
	"pilaster_color": "#c7ad5a",
	"roof_color": "#b8603a",
	"door_color": "#5b3824",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "ColonialChurch"
	var church := Node3D.new()
	church.position.z = FACADE_Z
	root.add_child(church)

	var wall := LP.mat(LP.col(p.wall_color))
	var light := LP.mat(LP.col(p.trim_color))
	var trim := LP.mat(LP.col(p.pilaster_color))
	var opening := LP.mat(Color("2f3b42"), 0.04)
	var door := LP.mat(LP.col(p.door_color), 0.05, 0.8)

	# Nave principal y techo a dos aguas.
	LP.box(church, Vector3(16, 13, 30), Vector3(0, 6.5, -15), wall)
	LP.solid_box(church, Vector3(16, 13, 30), Vector3(0, 6.5, -15))
	LP.prism(church, Vector3(16.8, 3.5, 30.4), Vector3(0, 14.75, -15), LP.mat(LP.col(p.roof_color)))
	# Ventanas laterales de la nave.
	for z in [-9.0, -15.0, -21.0, -27.0]:
		for s in [-1, 1]:
			_arch(church, Vector3(8.0 * s, 5.5, z), 1.4, 3.6, 90 * s, opening)

	# Fachada.
	LP.box(church, Vector3(16, 13, 0.6), Vector3(0, 6.5, 0.3), wall)
	LP.box(church, Vector3(17, 0.6, 1.2), Vector3(0, 13.3, 0.4), light)
	LP.box(church, Vector3(16.4, 0.35, 0.9), Vector3(0, 7.0, 0.55), light)

	# Frontón triangular con óculo y cruz.
	LP.prism(church, Vector3(16, 4, 0.8), Vector3(0, 15.6, 0.3), wall)
	for s in [-1, 1]:
		LP.box(church, Vector3(9.3, 0.4, 1.1), Vector3(-4.0 * s, 15.75, 0.4), light,
				Vector3(0, 0, 26.57 * s))
	LP.cylinder(church, 1.15, 1.15, 0.3, 12, Vector3(0, 15.0, 0.7), light, Vector3(90, 0, 0))
	LP.cylinder(church, 0.85, 0.85, 0.3, 12, Vector3(0, 15.0, 0.8), opening, Vector3(90, 0, 0))
	var cross := Cross.build({"size": 1.0})
	cross.position = Vector3(0, 17.6, 0.3)
	church.add_child(cross)

	# Pilastras.
	for x in [-7.6, -5.8, -1.9, 1.9, 5.8, 7.6]:
		LP.box(church, Vector3(0.9, 12.6, 0.5), Vector3(x, 6.6, 0.8), trim)
		LP.box(church, Vector3(1.2, 1.0, 0.8), Vector3(x, 0.5, 0.8), light)
		LP.box(church, Vector3(1.15, 0.4, 0.75), Vector3(x, 12.7, 0.8), light)

	# Puertas con arco.
	_arch(church, Vector3(0, 0, 0.62), 3.2, 5.6, 0, light)
	_arch(church, Vector3(0, 0, 0.78), 2.5, 5.0, 0, door)
	for s in [-1, 1]:
		_arch(church, Vector3(3.9 * s, 0, 0.62), 2.4, 4.4, 0, light)
		_arch(church, Vector3(3.9 * s, 0, 0.78), 1.8, 3.9, 0, door)
		LP.box(church, Vector3(0.8, 1.4, 0.3), Vector3(3.9 * s, 9.6, 0.7), opening)

	# Óculo central sobre la puerta.
	LP.cylinder(church, 1.0, 1.0, 0.3, 12, Vector3(0, 9.6, 0.7), light, Vector3(90, 0, 0))
	LP.cylinder(church, 0.7, 0.7, 0.3, 12, Vector3(0, 9.6, 0.8), opening, Vector3(90, 0, 0))

	# Escalinata (colisión como rampa).
	for i in 3:
		var depth := 4.0 - i * 1.3
		LP.box(church, Vector3(26 - i, 0.25, depth), Vector3(0, 0.125 + i * 0.25, depth * 0.5), light)
	_ramp(church, Vector3(26, 0.75, 4.0))

	# Torres.
	for s in [-1, 1]:
		var tower := BellTower.build({"wall_color": p.wall_color, "trim_color": p.trim_color})
		tower.position = Vector3(10.25 * s, 0, -1.9)
		church.add_child(tower)
	return root


static func _arch(parent: Node3D, pos: Vector3, width: float, height: float, rot_y: float,
		material: Material) -> void:
	var a := Arch.build({"width": width, "height": height, "material": material})
	a.position = pos
	a.rotation_degrees.y = rot_y
	parent.add_child(a)


## Rampa invisible: sube desde z = size.z (altura 0) hasta z = 0 (altura size.y).
static func _ramp(parent: Node3D, size: Vector3) -> void:
	var hx := size.x * 0.5
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([
		Vector3(-hx, 0, size.z), Vector3(hx, 0, size.z),
		Vector3(-hx, 0, 0), Vector3(hx, 0, 0),
		Vector3(-hx, size.y, 0), Vector3(hx, size.y, 0),
	])
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
