extends "res://scripts/npc/npc_body.gd"
## Rana oficinista: vuelve del trabajo. Camina entre puntos de la plaza, se
## detiene un rato y sigue; si el jugador pasa cerca, lo saluda. Es inofensiva:
## si la golpean se sobresalta y sigue. Lo que lleva en las manos lo usa sola
## (scripts/character/prop_carry.gd).

@export var walk_speed := 1.3
@export var pause_min := 1.0
@export var pause_max := 3.5
## Distancia a la que saluda al jugador y segundos entre saludos.
@export var greet_range := 3.2
@export var greet_cooldown := 14.0

## Saludos hechos (para las pruebas).
var greetings := 0

var waypoints: Array = []
var _target := Vector3.ZERO
var _pause := 0.0
var _stuck := 0.0
var _rng := RandomNumberGenerator.new()
var _player: Node3D
var _greet_cd := 3.0
var _greeting := 0.0


func _ready() -> void:
	_rng.seed = hash(name)
	walk_speed *= _rng.randf_range(0.85, 1.15)
	_pick_target()
	_player = get_parent().get_node_or_null("Player")


func _behave(delta: float) -> void:
	# Saludo: si el jugador pasa cerca, se detiene, lo mira y levanta la mano.
	_greet_cd -= delta
	if _greeting > 0.0:
		_greeting -= delta
		face(_player.global_position - global_position, delta)
		return
	if _player and _greet_cd <= 0.0 and _player.has_method("is_targetable") and _player.is_targetable() \
			and global_position.distance_to(_player.global_position) < greet_range:
		_greet_cd = greet_cooldown
		_greeting = 1.3
		greetings += 1
		animator.play_action("wave")
		return
	if _pause > 0.0:
		_pause -= delta
		return
	var left := walk_to(_target, walk_speed)
	_stuck = _stuck + delta if hspeed() < 0.3 else 0.0
	if left < 0.6 or _stuck > 1.5:
		_pause = _rng.randf_range(pause_min, pause_max)
		_pick_target()


func _animate(_delta: float) -> void:
	var s := hspeed()
	animator.set_locomotion("walk" if s > 0.25 else "idle", clampf(s / 1.5, 0.5, 1.3) if s > 0.25 else 1.0)


func _pick_target() -> void:
	_stuck = 0.0
	if waypoints.is_empty():
		_target = global_position
		return
	_target = waypoints[_rng.randi() % waypoints.size()]
