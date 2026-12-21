extends Node3D
## Piedra lanzada por una rata: vuela en parábola y daña al objetivo si lo
## alcanza. Sin física: se mueve sola y se elimina al tocar el suelo o acertar.
## Se puede esquivar (rodar o moverse de lado) porque apunta a donde estaba el
## objetivo al soltarla.

const KC := preload("res://scripts/kit/kit_common.gd")
const Props := preload("res://scripts/kit/character_props.gd")

const GRAVITY := 14.0

var velocity := Vector3.ZERO
var target: Node3D
var damage := 9.0
var attacker: Node
var hit_radius := 0.55
## Para las pruebas: true si le dio al objetivo.
var landed_hit := false

static var _mesh: ArrayMesh


## Crea la piedra en `from` rumbo a `to` con un tiempo de vuelo dado.
static func launch(parent: Node, from: Vector3, to: Vector3, flight: float, p_target: Node3D, p_damage: float, p_attacker: Node) -> Node3D:
	var s: Node3D = load("res://scripts/npc/thrown_stone.gd").new()
	s.name = "Piedra"
	s.target = p_target
	s.damage = p_damage
	s.attacker = p_attacker
	var d := to - from
	s.velocity = Vector3(d.x / flight, d.y / flight + 0.5 * GRAVITY * flight, d.z / flight)
	if _mesh == null:
		var c := KC.ctx({})
		Props.stone(c, "", Vector3.ZERO, 0.075)
		_mesh = KC.static_mesh(c.parts).mesh
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	s.add_child(mi)
	parent.add_child(s)
	s.global_position = from
	return s


func _physics_process(delta: float) -> void:
	velocity.y -= GRAVITY * delta
	global_position += velocity * delta
	rotate_x(9.0 * delta)
	if is_instance_valid(target) and (not target.has_method("is_targetable") or target.is_targetable()):
		var chest: Vector3 = target.global_position + Vector3.UP * 0.9
		if global_position.distance_to(chest) < hit_radius + 0.35:
			landed_hit = true
			target.take_damage({"damage": damage, "knockback": Vector3(velocity.x, 0, velocity.z).normalized() * 3.0, "attacker": attacker})
			queue_free()
			return
	if global_position.y < 0.05:
		queue_free()
