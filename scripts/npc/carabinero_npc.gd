extends "res://scripts/npc/npc_body.gd"
## Carabinero de Chile (chr-carabinero-01 / chr-carabinero-guard-01). Tres modos:
##   guard:   firme en su puesto (clip `attention`) mirando `look_dir`; La Moneda,
##            Catedral, Casa Central.
##   patrol:  patrulla a pie entre `waypoints` (veredas, paseos). Si tiene `partner`,
##            camina a su lado (parejas de contexturas distintas).
##   traffic: de pie en una esquina mirando el cruce; cada tanto levanta la mano.
## Con el jugador: si pasa tranquilo cerca, lo mira (y en patrulla o tránsito, a
## veces lo saluda). Regla: SOLO atacan si el jugador los golpea (hit_received
## con attacker = jugador); nunca por cercanía, por correr ni por golpear a otros.
## Tras el golpe, la guardia lo encara sin dejar el puesto y la patrulla o el de
## tránsito lo persigue un rato sin pasar `leash`; si lo tienen al alcance,
## contraatacan con un puñetazo (take_damage del jugador, como los mobs). Al
## terminar la alerta vuelven a su puesto o ruta.

enum Mode { GUARD, PATROL, TRAFFIC }

@export var mode := Mode.PATROL
@export var walk_speed := 1.2
@export var chase_speed := 4.2
## Segundos de persecución o alerta tras un golpe.
@export var alert_time := 5.0
## Distancia máxima a la que se aleja de su puesto persiguiendo.
@export var leash := 14.0
## Distancia a la que mira (y quizás saluda) al jugador.
@export var notice_range := 5.0
@export var greet_cooldown := 18.0
## Contraataque (solo tras ser golpeado por el jugador).
@export var counter_damage := 8.0
@export var counter_knockback := 4.5
@export var counter_reach := 1.5
@export var counter_cooldown := 1.1

## Puesto y orientación (guard / traffic); se toman de la posición inicial si no se fijan.
var home := Vector3.INF
var look_dir := Vector3.ZERO
var waypoints: Array = []
## Compañero de patrulla: si existe, este carabinero lo sigue a su lado.
var partner: Node3D
## Lado del compañero (+1 derecha, -1 izquierda) y separación (m).
var partner_side := 1.0
var partner_gap := 1.1
var target: Node3D

## Para las pruebas: saludos hechos, persecuciones iniciadas.
var greetings := 0
var chases := 0
var counters := 0

var _alert := 0.0
var _greet_cd := 4.0
var _gesture := 0.0
var _wp := 0
var _pause := 0.0
var _stuck := 0.0
var _rng := RandomNumberGenerator.new()
var _started := false
## Quién lo golpeó (el jugador): solo a él persigue y contraataca.
var _foe: Node3D
var _swing := -1.0
var _swing_done := false
var _swing_cd := 0.0


func _ready() -> void:
	_rng.seed = hash(name)
	walk_speed *= _rng.randf_range(0.9, 1.1)
	if target == null:
		target = get_parent().get_node_or_null("Player")
	_gesture = _rng.randf_range(3.0, 7.0)
	hit_received.connect(_on_hit)


## Puesto y ruta se toman en el primer cuadro: el spawner fija la posición
## después de agregar el nodo al árbol.
func _start() -> void:
	_started = true
	if home == Vector3.INF:
		home = global_position
	if look_dir == Vector3.ZERO:
		look_dir = facing()
	look_dir.y = 0.0
	model.rotation.y = atan2(look_dir.x, look_dir.z)
	if not waypoints.is_empty():
		_wp = _nearest_waypoint()


func _on_hit(hit: Dictionary) -> void:
	# Solo cuenta un golpe del jugador (el que es objetivo de los mobs).
	var who: Variant = hit.get("attacker")
	if not (who is Node3D) or not (who as Node3D).has_method("take_damage") or not (who as Node3D).has_method("is_targetable"):
		return
	_foe = who
	if _alert <= 0.0:
		chases += 1
	_alert = alert_time


func _behave(delta: float) -> void:
	if not _started:
		_start()
	_greet_cd -= delta
	_swing_cd -= delta
	if _swing >= 0.0:
		_swing += delta
		if not _swing_done and _swing >= 0.16:
			_swing_done = true
			_try_counter()
		if _swing >= 0.32:
			_swing = -1.0
	var to_player := Vector3.INF
	if target and (not target.has_method("is_targetable") or target.is_targetable()):
		to_player = target.global_position - global_position
		to_player.y = 0.0
	if _alert > 0.0:
		_alert -= delta
		_react(delta, to_player)
		return
	match mode:
		Mode.GUARD:
			_hold_post(delta, look_dir, to_player, false)
		Mode.TRAFFIC:
			_hold_post(delta, look_dir, to_player, true)
		_:
			_patrol(delta, to_player)


## Reacción a un golpe: la guardia encara al jugador sin dejar el puesto; los
## demás lo persiguen hasta `leash` de su puesto y luego vuelven.
func _react(delta: float, _to_player: Vector3) -> void:
	if _foe == null or not is_instance_valid(_foe) or not _foe.is_targetable():
		_alert = 0.0
		return
	var to_foe := _foe.global_position - global_position
	to_foe.y = 0.0
	var away := (global_position - _anchor()).length()
	if to_foe.length() <= counter_reach:
		face(to_foe, delta)
		if _swing < 0.0 and _swing_cd <= 0.0 and facing().dot(to_foe.normalized()) > 0.5:
			_swing = 0.0
			_swing_done = false
			_swing_cd = counter_cooldown
			animator.play_action("punch_right")
		return
	if mode == Mode.GUARD or away > leash:
		face(to_foe, delta)
		if mode == Mode.GUARD and global_position.distance_to(home) > 0.3:
			walk_to(home, walk_speed)
		return
	walk_to(_foe.global_position, chase_speed)


## Golpe del contraataque: solo al jugador que lo atacó, si sigue cerca y al frente.
func _try_counter() -> void:
	if _foe == null or not is_instance_valid(_foe) or not _foe.is_targetable():
		return
	var to := _foe.global_position - global_position
	to.y = 0.0
	if to.length() <= counter_reach + 0.35 and facing().dot(to.normalized()) > 0.3:
		counters += 1
		_foe.take_damage({"damage": counter_damage, "knockback": to.normalized() * counter_knockback, "attacker": self, "weapon": "fist"})


func _hold_post(delta: float, dir: Vector3, to_player: Vector3, gestures: bool) -> void:
	var back := global_position.distance_to(home)
	if back > 0.4:
		# Vuelve a su puesto; a paso rápido si la persecución lo alejó.
		walk_to(home, walk_speed * (2.4 if back > 3.0 else 1.0))
		return
	var near := to_player != Vector3.INF and to_player.length() < notice_range
	# La guardia no gira el cuerpo: sigue firme. Tránsito mira al jugador que pasa.
	face(to_player if (near and gestures) else dir, delta)
	if not gestures:
		return
	_gesture -= delta
	if near and _greet_cd <= 0.0:
		_greet_cd = greet_cooldown
		greetings += 1
		animator.play_action("wave")
	elif _gesture <= 0.0 and not animator.is_action_playing():
		# Dirige el tránsito: levanta la mano hacia el cruce.
		_gesture = _rng.randf_range(4.0, 9.0)
		animator.play_action("wave")


func _patrol(delta: float, to_player: Vector3) -> void:
	if to_player != Vector3.INF and to_player.length() < notice_range * 0.6 and _greet_cd <= 0.0:
		_greet_cd = greet_cooldown
		greetings += 1
		_pause = 1.4
		animator.play_action("wave")
	if _pause > 0.0:
		_pause -= delta
		if to_player != Vector3.INF and to_player.length() < notice_range:
			face(to_player, delta)
		return
	if partner and is_instance_valid(partner):
		# Camina al lado del compañero, un poco atrás.
		var side := (partner as Node3D).global_transform.basis.x
		var fwd := Vector3.ZERO
		if partner.has_method("facing"):
			side = partner.facing().cross(Vector3.UP).normalized()
			fwd = partner.facing()
		var spot: Vector3 = partner.global_position + side * partner_side * partner_gap - fwd * 0.2
		if walk_to(spot, walk_speed * 1.25) < 0.3 and partner.has_method("facing"):
			face(partner.facing(), delta)
		return
	if waypoints.is_empty():
		_hold_post(delta, look_dir, to_player, false)
		return
	var left := walk_to(waypoints[_wp], walk_speed)
	_stuck = _stuck + delta if hspeed() < 0.3 else 0.0
	if left < 0.6 or _stuck > 1.5:
		_stuck = 0.0
		_wp = (_wp + 1) % waypoints.size()
		_pause = _rng.randf_range(1.0, 3.0)


func _animate(_delta: float) -> void:
	var s := hspeed()
	if s > 2.6:
		animator.set_locomotion("run", clampf(s / 4.5, 0.6, 1.3))
	elif s > 0.25:
		animator.set_locomotion("walk", clampf(s / 1.5, 0.5, 1.3))
	elif mode == Mode.GUARD and _alert <= 0.0:
		animator.set_locomotion("attention", 1.0)
	else:
		animator.set_locomotion("idle", 1.0)


func _anchor() -> Vector3:
	if mode == Mode.PATROL and not waypoints.is_empty():
		return waypoints[_wp]
	return home


func _nearest_waypoint() -> int:
	var best := 0
	for i in waypoints.size():
		if global_position.distance_to(waypoints[i]) < global_position.distance_to(waypoints[best]):
			best = i
	return best
