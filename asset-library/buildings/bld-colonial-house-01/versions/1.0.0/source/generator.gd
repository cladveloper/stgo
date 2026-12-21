extends RefCounted
## Casa colonial paramétrica: volumen, techo de tejas a dos aguas y ventanas en
## las cuatro caras. Origen en el centro de la base; cumbrera a lo largo de Z.

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {
	"size": [10.0, 6.5, 14.0],
	"color": "#de9a48",
	"roof_color": "#b8603a",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var size := LP.v3(p.size)
	var h := Node3D.new()
	h.name = "ColonialHouse"
	var wall := LP.mat(LP.col(p.color))
	var opening := LP.mat(Color("5a4030"), 0.05)
	LP.box(h, size, Vector3(0, size.y * 0.5, 0), wall)
	LP.prism(h, Vector3(size.x + 1.0, 2.4, size.z + 1.0), Vector3(0, size.y + 1.2, 0),
			LP.mat(LP.col(p.roof_color)))
	# Ventanas en las cuatro caras.
	for z in range(int(-size.z * 0.5) + 2, int(size.z * 0.5) - 1, 3):
		for s in [-1, 1]:
			LP.box(h, Vector3(0.2, 1.4, 0.9), Vector3(size.x * 0.5 * s, size.y * 0.55, z), opening)
	for x in range(int(-size.x * 0.5) + 2, int(size.x * 0.5) - 1, 3):
		for s in [-1, 1]:
			LP.box(h, Vector3(0.9, 1.4, 0.2), Vector3(x, size.y * 0.55, size.z * 0.5 * s), opening)
	LP.solid_box(h, size, Vector3(0, size.y * 0.5, 0))
	return h
