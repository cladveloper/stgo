extends "res://scripts/npc/npc_body.gd"
## Rana oficinista: vuelve del trabajo. Camina entre puntos de la plaza, se
## detiene un rato y sigue; si el jugador pasa cerca, lo saluda. Es inofensiva:
## si la golpean huye corriendo (lejos del atacante, hacia puntos de su ruta de
## vereda) y, tras unos segundos o al quedar lejos, se calma y sigue su rutina.
## Las ranas cercanas (≤ scare_range) se asustan y huyen también, sin contagiar más. Lo que lleva en las manos lo usa sola
## (scripts/character/prop_carry.gd).

@export var walk_speed := 1.3
@export var pause_min := 1.0
@export var pause_max := 3.5
## Distancia a la que saluda al jugador y segundos entre saludos.
@export var greet_range := 3.2
@export var greet_cooldown := 14.0
## Huida al ser golpeada.
@export var flee_speed := 3.8
@export var flee_time := 4.5
## Distancia al atacante a la que se calma antes de tiempo.
@export var calm_distance := 14.0
## Radio en que las ranas vecinas también se asustan.
@export var scare_range := 6.0

## Saludos hechos (para las pruebas).
var greetings := 0
## Huidas (para las pruebas).
var flights := 0

var waypoints: Array = []
var _target := Vector3.ZERO
var _pause := 0.0
var _stuck := 0.0
var _rng := RandomNumberGenerator.new()
var _player: Node3D
var _greet_cd := 3.0
var _greeting := 0.0
var _flee := 0.0
var _flee_from := Vector3.ZERO
var _flee_to := Vector3.ZERO
var _flee_stuck := 0.0
var _flee_turn := 1.0
## Sin camino de huida por la vereda: se agacha donde está (no se mete al tránsito).
var _cower := false
## Red vial (del world_manager de la escena): la huida no cruza la calzada.
var road_system: RefCounted


func _ready() -> void:
	_rng.seed = hash(name)
	walk_speed *= _rng.randf_range(0.85, 1.15)
	_pick_target()
	_player = get_parent().get_node_or_null("Player")
	add_to_group("office_frogs")
	hit_received.connect(_on_hit)
	var wm = get_parent().get("world_manager")
	if road_system == null and wm != null:
		road_system = wm.get("road_system")


func _on_hit(hit: Dictionary) -> void:
	var who: Variant = hit.get("attacker")
	var from: Vector3 = (who as Node3D).global_position if who is Node3D else global_position - facing()
	scare(from, flee_time)
	# Las vecinas se asustan también (una sola vez: no contagian).
	for f in get_tree().get_nodes_in_group("office_frogs"):
		if f != self and (f as Node3D).global_position.distance_to(global_position) <= scare_range and f.has_method("scare"):
			f.scare(from, flee_time * 0.7)


## Huye de `from` durante `time` segundos.
func scare(from: Vector3, time: float) -> void:
	if _flee <= 0.0:
		flights += 1
	_flee = maxf(_flee, time)
	_flee_from = from
	_greeting = 0.0
	_pause = 0.0
	_flee_to = _flee_target()
	_cower = _flee_to.distance_to(global_position) < 0.1


## Destino de huida: el punto de su ruta de vereda más cercano que la aleje del
## atacante y al que llegue en línea recta (sin edificios entremedio). Si no hay,
## corre alejándose, girando de a poco hasta encontrar un camino despejado.
func _flee_target(turn := 0.0) -> Vector3:
	var away := global_position - _flee_from
	away.y = 0.0
	if away.length() < 0.1:
		away = facing()
	away = away.normalized().rotated(Vector3.UP, turn)
	var here := global_position.distance_to(_flee_from)
	var best := Vector3.INF
	var best_len := INF
	for w in waypoints:
		var d: Vector3 = (w as Vector3) - global_position
		d.y = 0.0
		if d.length() < 3.0 or d.normalized().dot(away) < 0.0 or (w as Vector3).distance_to(_flee_from) < here + 2.0:
			continue
		if d.length() < best_len and _clear_to(w) and _off_road_to(w):
			best_len = d.length()
			best = w
	if best != Vector3.INF:
		return best
	for k in 7:
		var dir := away.rotated(Vector3.UP, _flee_turn * k * 0.45)
		var p := global_position + dir * 8.0
		if _clear_to(p) and _off_road_to(p):
			return p
	# Sin salida por la vereda: se queda (se agacha) antes que meterse a la calle.
	return global_position if road_system != null else global_position + away * 8.0


## ¿El tramo en línea recta hasta `p` queda fuera de la calzada? (cada 1 m)
func _off_road_to(p: Vector3) -> bool:
	if road_system == null:
		return true
	var a := Vector2(global_position.x, global_position.z)
	var b := Vector2(p.x, p.z)
	var n := maxi(int(a.distance_to(b)), 1)
	for i in range(1, n + 1):
		if road_system.is_on_road(a.lerp(b, float(i) / n), 0.2):
			return false
	return true


## ¿Hay línea recta despejada (sin cuerpos sólidos) hasta `p`?
func _clear_to(p: Vector3) -> bool:
	var from := global_position + Vector3.UP * 0.8
	var q := PhysicsRayQueryParameters3D.create(from, Vector3(p.x, from.y, p.z))
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _behave(delta: float) -> void:
	if _flee > 0.0:
		_flee -= delta
		var far := global_position.distance_to(_flee_from) > calm_distance
		# Atascada contra algo: prueba otra dirección (alterna lados).
		_flee_stuck = _flee_stuck + delta if hspeed() < 0.6 and stun <= 0.0 else 0.0
		if _flee_stuck > 0.35 and not _cower:
			_flee_stuck = 0.0
			_flee_turn = -_flee_turn
			_flee_to = _flee_target(_flee_turn * 1.2)
			_cower = _flee_to.distance_to(global_position) < 0.1
		if far or walk_to(_flee_to, flee_speed) < 0.8:
			if far or _flee <= 0.0:
				# Se calma: retoma su rutina tras recuperar el aliento.
				_flee = 0.0
				_cower = false
				_pause = _rng.randf_range(1.0, 2.0)
				_pick_target()
			elif not _cower:
				_flee_to = _flee_target()
		if _flee <= 0.0 and _pause <= 0.0:
			_pick_target()
		return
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
	if _cower and _flee > 0.0:
		animator.set_locomotion("crouch_idle", 1.0)
		return
	if s > 2.4:
		animator.set_locomotion("run", clampf(s / 4.5, 0.6, 1.3))
		return
	animator.set_locomotion("walk" if s > 0.25 else "idle", clampf(s / 1.5, 0.5, 1.3) if s > 0.25 else 1.0)


func _pick_target() -> void:
	_stuck = 0.0
	if waypoints.is_empty():
		_target = global_position
		return
	_target = waypoints[_rng.randi() % waypoints.size()]
