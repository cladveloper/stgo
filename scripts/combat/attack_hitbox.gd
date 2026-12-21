extends RefCounted
## AttackHitbox: detección de golpes con una consulta de esfera al espacio físico
## (sin nodos ni colisión con la malla visual). Solo encuentra hurtboxes
## (Area3D en la capa HURTBOX_LAYER) y entrega cada objetivo una sola vez por
## ataque, aunque la hitbox siga activa varios cuadros.
##
## Contrato de objetivo: un Area3D en HURTBOX_LAYER cuyo padre implementa
## take_hit(hit: Dictionary). Ver prop-training-dummy-01.

## Capa física 4 ("hurtbox" en project.godot).
const HURTBOX_LAYER := 1 << 3

var _shape := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _already_hit := {}


func _init() -> void:
	_query.shape = _shape
	_query.collide_with_areas = true
	_query.collide_with_bodies = false
	_query.collision_mask = HURTBOX_LAYER


## Llamar al iniciar cada ataque.
func begin() -> void:
	_already_hit.clear()


## Objetivos nuevos dentro de la esfera de golpe. origin: pies del atacante;
## facing: dirección horizontal del ataque.
func query(space: PhysicsDirectSpaceState3D, origin: Vector3, facing: Vector3, attack: Dictionary) -> Array:
	_shape.radius = attack.radius
	var center: Vector3 = origin + facing * attack.reach + Vector3.UP * attack.height
	_query.transform = Transform3D(Basis.IDENTITY, center)
	var out := []
	for r in space.intersect_shape(_query, 8):
		var area: Node = r.collider
		var target := area.get_parent()
		if target == null or not target.has_method("take_hit"):
			continue
		var id := target.get_instance_id()
		if _already_hit.has(id):
			continue
		_already_hit[id] = true
		out.append({"target": target, "point": center})
	return out
