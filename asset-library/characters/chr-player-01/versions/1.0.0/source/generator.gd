extends RefCounted
## Jugador v1: personaje de primitivas rígidas (sin esqueleto) con pivotes con
## nombre para animación procedural: Body/LegL, Body/LegR, Body/Upper,
## Body/Upper/ArmL, Body/Upper/ArmR. Origen en los pies; mira hacia +Z.

const LP := preload("res://scripts/lowpoly.gd")

const COL_SKIN := Color("f0c49a")
const COL_SKIN_DARK := Color("e2a87e")
const COL_HAIR := Color("1d1c20")
const COL_SWEATER := Color("45464b")
const COL_PANTS := Color("223085")
const COL_SHOES := Color("e4e4e0")
const COL_STUBBLE := Color("cf7338")


static func build(_params := {}) -> Node3D:
	var skin := LP.mat(COL_SKIN, 0.03, 0.3)
	var hair := LP.mat(COL_HAIR, 0.15, 0.25)
	var sweater := LP.mat(COL_SWEATER, 0.05, 0.3)
	var pants := LP.mat(COL_PANTS, 0.05, 0.3)
	var shoes := LP.mat(COL_SHOES, 0.03, 0.3)
	var white := LP.mat(Color.WHITE, 0.0)
	var black := LP.mat(Color("111111"), 0.0)

	var root := Node3D.new()
	root.name = "PlayerCharacter"
	# Modelado mirando a -Z; se gira 180° para cumplir la convención (+Z).
	var body := Node3D.new()
	body.name = "Body"
	body.rotation_degrees.y = 180
	root.add_child(body)

	# Piernas (pivote en la cadera).
	var leg_l := _limb_pivot(body, Vector3(-0.12, 0.8, 0), "LegL")
	var leg_r := _limb_pivot(body, Vector3(0.12, 0.8, 0), "LegR")
	for leg in [leg_l, leg_r]:
		LP.cylinder(leg, 0.11, 0.1, 0.7, 6, Vector3(0, -0.35, 0), pants)
		LP.box(leg, Vector3(0.2, 0.12, 0.34), Vector3(0, -0.73, -0.06), shoes)

	var upper := _limb_pivot(body, Vector3.ZERO, "Upper")

	# Torso con polerón.
	LP.cylinder(upper, 0.23, 0.27, 0.64, 6, Vector3(0, 1.1, 0), sweater,
			Vector3.ZERO, Vector3(1, 1, 0.75))
	LP.cylinder(upper, 0.08, 0.08, 0.16, 6, Vector3(0, 1.46, 0), skin)

	# Brazos (pivote en el hombro).
	var arm_l := _limb_pivot(upper, Vector3(-0.31, 1.36, 0), "ArmL")
	var arm_r := _limb_pivot(upper, Vector3(0.31, 1.36, 0), "ArmR")
	for arm in [arm_l, arm_r]:
		LP.cylinder(arm, 0.08, 0.07, 0.56, 5, Vector3(0, -0.27, 0), sweater)
		LP.sphere(arm, 0.07, 6, 3, Vector3(0, -0.6, 0), skin)

	# Cabeza (mira hacia -Z).
	var head_c := Vector3(0, 1.7, 0)
	var head_r := 0.28
	LP.sphere(upper, head_r, 8, 5, head_c, skin)
	# Nariz grande.
	LP.sphere(upper, 0.09, 6, 4, head_c + Vector3(0, -0.07, -0.33), LP.mat(COL_SKIN_DARK, 0.03, 0.3),
			Vector3(0.9, 0.8, 1.6))
	# Ojos ovalados con pupilas.
	for s in [-1, 1]:
		LP.sphere(upper, 0.1, 8, 5, head_c + Vector3(0.095 * s, 0.03, -0.235), white,
				Vector3(1, 1.3, 0.55))
		LP.sphere(upper, 0.035, 6, 3, head_c + Vector3(0.075 * s, 0.0, -0.29), black)
	# Boca.
	LP.box(upper, Vector3(0.12, 0.018, 0.03), head_c + Vector3(0.02, -0.17, -0.235),
			LP.mat(Color("6a3020"), 0.0))
	# Barba de pocos días: puntitos sobre la mandíbula.
	var stubble := LP.mat(COL_STUBBLE, 0.0)
	var dots := [
		Vector2(-0.13, -0.12), Vector2(-0.07, -0.2), Vector2(0.0, -0.23), Vector2(0.08, -0.21),
		Vector2(0.14, -0.13), Vector2(-0.1, -0.16), Vector2(0.11, -0.17), Vector2(-0.03, -0.18),
		Vector2(0.05, -0.15), Vector2(-0.16, -0.06), Vector2(0.17, -0.07),
	]
	for d in dots:
		var z := -sqrt(maxf(head_r * head_r - d.x * d.x - d.y * d.y, 0.0)) - 0.005
		LP.box(upper, Vector3(0.025, 0.025, 0.02), head_c + Vector3(d.x, d.y, z), stubble)

	# Pelo afro: volumen grande + patillas.
	LP.sphere(upper, 0.46, 9, 6, head_c + Vector3(0, 0.27, 0.15), hair)
	for s in [-1, 1]:
		LP.sphere(upper, 0.18, 7, 4, head_c + Vector3(0.24 * s, -0.02, 0.12), hair)
		LP.sphere(upper, 0.22, 7, 4, head_c + Vector3(0.3 * s, 0.14, 0.2), hair)

	return root


static func _limb_pivot(parent: Node3D, pos: Vector3, node_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n
