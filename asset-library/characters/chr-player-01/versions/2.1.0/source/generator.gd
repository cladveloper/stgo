extends RefCounted
## Jugador v2.1: malla low poly con skinning sobre rig-humanoid-01; cuerpo atlético.
## Conserva la identidad del v1 (afro, ojos ovalados, nariz grande, barba de
## puntos, polerón gris, jeans azules, zapatillas blancas) y mejora el cuerpo:
## rodillas y codos, manos, zapatillas con suela, polerón con puños, pretina,
## cuello y capucha, y un afro con más volumen en la silueta.
## Origen en los pies; mira hacia +Z. Una superficie por material (10).
## Las animaciones NO viven aquí: ver anim-humanoid-locomotion-01.

const LP := preload("res://scripts/lowpoly.gd")
const Rig := preload("res://asset-library/characters/rig-humanoid-01/source/generator.gd")

const DEFAULTS := {
	"skin": "#f0c49a",
	"nose": "#e2a87e",
	"hair": "#1d1c20",
	"sweater": "#45464b",
	"sweater_trim": "#34353a",
	"pants": "#223085",
	"shoes": "#e4e4e0",
	"stubble": "#cf7338",
}

const HEAD_CENTER := Vector3(0, 1.7, 0)
const HEAD_RADIUS := 0.28


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var skin := LP.mat(LP.col(p.skin), 0.03, 0.3)
	var nose := LP.mat(LP.col(p.nose), 0.03, 0.3)
	var hair := LP.mat(LP.col(p.hair), 0.15, 0.25)
	var sweater := LP.mat(LP.col(p.sweater), 0.05, 0.3)
	var trim := LP.mat(LP.col(p.sweater_trim), 0.04, 0.3) # puños, pretina, cuello, suelas
	var pants := LP.mat(LP.col(p.pants), 0.05, 0.3)
	var shoes := LP.mat(LP.col(p.shoes), 0.03, 0.3)
	var white := LP.mat(Color.WHITE, 0.0)
	var black := LP.mat(Color("111111"), 0.0) # pupilas y boca
	var stubble := LP.mat(LP.col(p.stubble), 0.0)

	var root := Node3D.new()
	root.name = "PlayerCharacter"
	var skel := Rig.build_skeleton()
	root.add_child(skel)

	var parts := []

	# --- Piernas y zapatillas (muslos y pantorrillas marcados) -----------------
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		var x: float = 0.11 * s
		_add(parts, Rig.cyl(0.112, 0.088, 0.43, 7), side + "UpperLeg", Vector3(x, 0.69, 0), pants)
		_add(parts, Rig.cyl(0.088, 0.072, 0.38, 6), side + "LowerLeg", Vector3(x, 0.3, 0), pants)
		_add(parts, Rig.sph(0.075, 6, 3), side + "LowerLeg", Vector3(x, 0.36, -0.025), pants, Vector3(1, 1.6, 1)) # pantorrilla
		_add(parts, Rig.cyl(0.09, 0.09, 0.06, 6), side + "LowerLeg", Vector3(x, 0.13, 0), pants) # basta
		_add(parts, Rig.box(Vector3(0.17, 0.1, 0.27)), side + "Foot", Vector3(x, 0.08, 0.03), shoes)
		_add(parts, Rig.sph(0.085, 6, 3), side + "Foot", Vector3(x, 0.07, 0.16), shoes, Vector3(1, 0.65, 1.05))
		_add(parts, Rig.box(Vector3(0.18, 0.035, 0.33)), side + "Foot", Vector3(x, 0.018, 0.06), trim)

	# --- Cadera y torso atlético en V (polerón) -------------------------------
	_add(parts, Rig.cyl(0.19, 0.205, 0.2, 7), "Hips", Vector3(0, 0.92, 0), pants, Vector3(1, 1, 0.74))
	_add(parts, Rig.cyl(0.215, 0.215, 0.07, 7), "Spine", Vector3(0, 1.0, 0), trim, Vector3(1, 1, 0.76))
	_add(parts, Rig.cyl(0.215, 0.205, 0.2, 7), "Spine", Vector3(0, 1.12, 0), sweater, Vector3(1, 1, 0.72))
	_add(parts, Rig.cyl(0.27, 0.215, 0.3, 7), "Chest", Vector3(0, 1.33, 0), sweater, Vector3(1, 1, 0.68)) # pecho ancho arriba
	_add(parts, Rig.cyl(0.09, 0.12, 0.05, 7), "Chest", Vector3(0, 1.49, 0), trim)
	_add(parts, Rig.sph(0.14, 7, 4), "Chest", Vector3(0, 1.47, -0.11), trim, Vector3(1.5, 0.55, 0.85)) # capucha
	for s in [1.0, -1.0]:
		_add(parts, Rig.sph(0.105, 6, 4), "Chest", Vector3(0.245 * s, 1.4, 0), sweater, Vector3(1.05, 0.9, 1)) # deltoide
	_add(parts, Rig.cyl(0.066, 0.074, 0.12, 6), "Neck", Vector3(0, 1.52, 0), skin)

	# --- Brazos ---------------------------------------------------------------
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0 else "Right"
		_add(parts, Rig.cyl(0.08, 0.068, 0.3, 6), side + "UpperArm", Vector3(0.26 * s, 1.25, 0), sweater)
		_add(parts, Rig.cyl(0.068, 0.058, 0.25, 6), side + "LowerArm", Vector3(0.277 * s, 0.99, 0), sweater)
		_add(parts, Rig.cyl(0.066, 0.066, 0.05, 6), side + "LowerArm", Vector3(0.283 * s, 0.885, 0), trim)
		_add(parts, Rig.sph(0.066, 6, 4), side + "Hand", Vector3(0.287 * s, 0.82, 0), skin, Vector3(0.85, 1.05, 0.95))
		_add(parts, Rig.sph(0.028, 5, 3), side + "Hand", Vector3(0.266 * s, 0.84, 0.045), skin)

	# --- Cabeza ---------------------------------------------------------------
	var c := HEAD_CENTER
	_add(parts, Rig.sph(HEAD_RADIUS, 8, 5), "Head", c, skin)
	_add(parts, Rig.sph(0.09, 6, 4), "Head", c + Vector3(0, -0.07, 0.33), nose, Vector3(0.9, 0.8, 1.6))
	for s in [1.0, -1.0]:
		_add(parts, Rig.sph(0.1, 8, 5), "Head", c + Vector3(0.095 * s, 0.03, 0.235), white, Vector3(1, 1.3, 0.55))
		_add(parts, Rig.sph(0.035, 6, 3), "Head", c + Vector3(0.075 * s, 0.0, 0.29), black)
	_add(parts, Rig.box(Vector3(0.12, 0.018, 0.03)), "Head", c + Vector3(-0.02, -0.17, 0.235), black)
	# Barba de pocos días: puntos sobre la superficie de la mandíbula.
	for d in [Vector2(-0.13, -0.12), Vector2(-0.07, -0.2), Vector2(0.0, -0.23), Vector2(0.08, -0.21),
			Vector2(0.14, -0.13), Vector2(-0.1, -0.16), Vector2(0.11, -0.17), Vector2(-0.03, -0.18),
			Vector2(0.05, -0.15), Vector2(-0.16, -0.06), Vector2(0.17, -0.07)]:
		var z := sqrt(maxf(HEAD_RADIUS * HEAD_RADIUS - d.x * d.x - d.y * d.y, 0.0)) + 0.005
		_add(parts, Rig.box(Vector3(0.025, 0.025, 0.02)), "Head", c + Vector3(-d.x, d.y, z), stubble)

	# --- Afro: volumen principal, patillas, laterales, nuca y bultos de corona ---
	_add(parts, Rig.sph(0.46, 9, 6), "Head", c + Vector3(0, 0.27, -0.15), hair)
	_add(parts, Rig.sph(0.3, 8, 5), "Head", c + Vector3(0, 0.1, -0.33), hair)
	for s in [1.0, -1.0]:
		_add(parts, Rig.sph(0.18, 7, 4), "Head", c + Vector3(0.24 * s, -0.02, -0.12), hair)
		_add(parts, Rig.sph(0.22, 7, 4), "Head", c + Vector3(0.3 * s, 0.14, -0.2), hair)
		_add(parts, Rig.sph(0.2, 7, 4), "Head", c + Vector3(0.22 * s, 0.48, -0.1), hair)

	Rig.skinned_mesh(skel, parts)
	return root


static func _add(parts: Array, mesh: PrimitiveMesh, bone: String, pos: Vector3, mat: Material,
		scl := Vector3.ONE) -> void:
	parts.append(Rig.part(mesh, bone, pos, mat, scl))
