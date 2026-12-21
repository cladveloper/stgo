extends RefCounted
## Muñeco de entrenamiento: poste con cuerpo acolchado, brazos y cabeza.
## Objetivo de combate: Area3D en la capa hurtbox + take_hit() (ver
## scripts/combat/attack_hitbox.gd). Al recibir golpes se balancea sobre su base.
## Origen en el centro de la base; frente hacia +Z. No se fusiona (LP.bake)
## porque el cuerpo se anima.

const LP := preload("res://scripts/lowpoly.gd")
const Behavior := preload("res://asset-library/props/prop-training-dummy-01/source/dummy_behavior.gd")

## Capa física 4 "hurtbox" (AttackHitbox.HURTBOX_LAYER).
const HURTBOX_LAYER := 1 << 3

const DEFAULTS := {
	"pad_color": "#a8473a",
	"band_color": "#5b3824",
	"wood_color": "#7a5c3c",
	"head_color": "#d9b77a",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "TrainingDummy"
	root.set_script(Behavior)
	root.set_meta("bake", false)
	var wood := LP.mat(LP.col(p.wood_color), 0.05, 0.4)
	var pad := LP.mat(LP.col(p.pad_color), 0.06, 0.3)
	var band := LP.mat(LP.col(p.band_color), 0.04, 0.3)
	var head := LP.mat(LP.col(p.head_color), 0.05, 0.3)

	# Base fija.
	LP.cylinder(root, 0.42, 0.48, 0.16, 8, Vector3(0, 0.08, 0), wood)

	# Cuerpo que se balancea (pivote en la base).
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position.y = 0.16
	root.add_child(pivot)
	LP.cylinder(pivot, 0.06, 0.07, 0.5, 6, Vector3(0, 0.25, 0), wood)
	LP.cylinder(pivot, 0.27, 0.3, 0.85, 8, Vector3(0, 0.88, 0), pad)
	for y in [0.6, 1.15]:
		LP.cylinder(pivot, 0.305, 0.305, 0.07, 8, Vector3(0, y, 0), band)
	LP.cylinder(pivot, 0.05, 0.05, 1.0, 6, Vector3(0, 1.12, 0), wood, Vector3(0, 0, 90)) # brazos
	for s in [-1, 1]:
		LP.sphere(pivot, 0.09, 6, 3, Vector3(0.52 * s, 1.12, 0), pad)
	LP.sphere(pivot, 0.2, 7, 4, Vector3(0, 1.52, 0), head)

	# Hurtbox (golpes) y colisión con el jugador.
	var hurt := Area3D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = HURTBOX_LAYER
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.45
	cyl.height = 1.75
	hs.shape = cyl
	hs.position.y = 0.9
	hurt.add_child(hs)
	root.add_child(hurt)
	var body := StaticBody3D.new()
	var bs := CollisionShape3D.new()
	var bcyl := CylinderShape3D.new()
	bcyl.radius = 0.32
	bcyl.height = 1.7
	bs.shape = bcyl
	bs.position.y = 0.85
	body.add_child(bs)
	root.add_child(body)
	return root
