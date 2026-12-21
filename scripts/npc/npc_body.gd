extends CharacterBody3D
## Base de personajes no jugables: cuerpo físico, modelo con rig-humanoid-01,
## CharacterAnimator (mismas animaciones que el jugador), hurtbox de combate y
## reacción a golpes. Los comportamientos (office_worker.gd, rat_zombie.gd)
## extienden esta base e implementan _behave().

const CharacterAnimator := preload("res://scripts/character/character_animator.gd")
const AttackHitbox := preload("res://scripts/combat/attack_hitbox.gd")

signal hit_received(hit: Dictionary)

@export var turn_speed := 8.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var model: Node3D
var animator: CharacterAnimator
var hurtbox: Area3D
## Segundos de aturdimiento restantes (tras un golpe no se mueve por su cuenta).
var stun := 0.0
var _wanted := Vector3.ZERO # velocidad horizontal deseada este cuadro


## height: altura aproximada (para cápsula y hurtbox); radius: radio de la cápsula.
func setup(p_model: Node3D, height: float, radius: float) -> void:
	model = p_model
	add_child(model)
	animator = CharacterAnimator.new(model)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	col.shape = cap
	col.position.y = height * 0.5
	add_child(col)
	# Subir la solera (lámina de colisión a 0.145 m): el borde toca la cápsula con
	# una normal a acos((r − 0.145) / r) de la vertical; con 45° sería una pared.
	floor_max_angle = clampf(acos(clampf((radius - 0.145) / radius, 0.0, 1.0)) + deg_to_rad(6.0), deg_to_rad(45.0), deg_to_rad(75.0))
	hurtbox = Area3D.new()
	hurtbox.collision_layer = AttackHitbox.HURTBOX_LAYER
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	var hs := CollisionShape3D.new()
	var hcap := CapsuleShape3D.new()
	hcap.radius = radius + 0.1
	hcap.height = height
	hs.shape = hcap
	hs.position.y = height * 0.5
	hurtbox.add_child(hs)
	add_child(hurtbox)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	stun -= delta
	_wanted = Vector3.ZERO
	if stun <= 0.0:
		_behave(delta)
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(_wanted, 12.0 * delta)
	velocity.x = h.x
	velocity.z = h.z
	move_and_slide()
	if _wanted.length() > 0.05:
		face(_wanted, delta)
	_animate(delta)


## Comportamiento propio: fijar el movimiento con walk_to() o stop().
func _behave(_delta: float) -> void:
	pass


## Clip de locomoción según la velocidad (los hijos pueden cambiarlo).
func _animate(_delta: float) -> void:
	pass


func walk_to(target: Vector3, speed: float) -> float:
	var d := target - global_position
	d.y = 0.0
	if d.length() > 0.05:
		_wanted = d.normalized() * speed
	return d.length()


func face(dir: Vector3, delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-turn_speed * delta))


func facing() -> Vector3:
	return Basis(Vector3.UP, model.rotation.y) * Vector3.BACK


func hspeed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Contrato de objetivo de combate (ver AttackHitbox).
func take_hit(hit: Dictionary) -> void:
	velocity += hit.knockback
	stun = 0.45
	animator.play_action("hit_reaction")
	var blink := model.find_child("Blink", true, false)
	if blink:
		blink.squint(0.35) # cierra los ojos al recibir el golpe
	hit_received.emit(hit)
