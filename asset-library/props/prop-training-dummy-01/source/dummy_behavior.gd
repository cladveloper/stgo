extends Node3D
## Reacción del muñeco de entrenamiento: se balancea como un resorte en la
## dirección del golpe. Implementa el contrato de objetivo de combate:
## take_hit(hit) con hit = {attack, damage, critical, step, knockback, point, attacker}.

signal hit_received(hit: Dictionary)

@export var stiffness := 60.0
@export var damping := 7.0
## Grados de inclinación por m/s de empuje.
@export var tilt_per_knockback := 4.0

var hits := 0
var total_damage := 0.0
var last_hit := {}

var _tilt := Vector2.ZERO # grados (x: adelante/atrás, y: lados) en espacio local
var _tilt_vel := Vector2.ZERO
var _pivot: Node3D


func _ready() -> void:
	_pivot = get_node("Pivot")


func take_hit(hit: Dictionary) -> void:
	hits += 1
	total_damage += hit.damage
	last_hit = hit
	var push: Vector3 = global_transform.basis.inverse() * hit.knockback
	_tilt_vel += Vector2(push.z, -push.x) * tilt_per_knockback * 6.0
	hit_received.emit(hit)


func _physics_process(delta: float) -> void:
	_tilt_vel += (-_tilt * stiffness - _tilt_vel * damping) * delta
	_tilt += _tilt_vel * delta
	_tilt = _tilt.limit_length(35.0)
	_pivot.rotation_degrees = Vector3(_tilt.x, 0, _tilt.y)
