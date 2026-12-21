extends "res://scripts/npc/npc_body.gd"
## Rata (mob). Vaga cerca de su guarida; si ve al jugador lo persigue y lo ataca
## con lo que lleve. Su perfil (scripts/npc/rat_profiles.gd) define el arma (daño,
## alcance, ritmo) y el tipo (vida, velocidad, esquiva y habilidad especial):
##   balanced  pelea de cerca y a veces esquiva
##   runner    rápida y frágil; esquiva seguido
##   brute     lenta y dura; no retrocede y embiste en línea recta
##   thrower   mantiene distancia y lanza piedras
##   leaper    salta sobre el jugador desde lejos
##   elder     lenta; su grito enfurece a las ratas cercanas
## Recibe daño del combate, muere y reaparece en su guarida un rato después.

const Profiles := preload("res://scripts/npc/rat_profiles.gd")
const ThrownStone := preload("res://scripts/npc/thrown_stone.gd")

enum State { WANDER, CHASE, ATTACK, DODGE, THROW, WINDUP, CHARGE, POUNCE, RALLY, RECOVER, DEAD }

@export var max_health := 45.0
@export var wander_speed := 0.7
@export var chase_speed := 1.7
@export var detect_range := 11.0
@export var lose_range := 16.0
@export var attack_range := 1.3
@export var attack_damage := 12.0
@export var attack_knockback := 4.5
@export var attack_cooldown := 1.6
## Momento del golpe en que se aplica el daño (s desde que empieza) y su largo.
@export var attack_hit_time := 0.36
@export var attack_duration := 0.65
@export var respawn_time := 9.0
## Probabilidad de esquivar cuando el jugador lanza un golpe cerca.
@export var dodge_chance := 0.0

var health := 0.0
var state := State.WANDER
var home := Vector3.ZERO
var target: Node3D # el jugador
## Perfil aplicado (para HUD, pruebas y depuración).
var weapon_key := ""
var ai_key := "balanced"
var special := ""
var armor := false
## Segundos de furia restantes (grito de una rata vieja).
var enraged := 0.0
## Contadores para las pruebas.
var dodges := 0
var throws := 0
var last_stone: Node3D

var _weapon: Dictionary = Profiles.weapon("")
var _attack_clip := "claw_swipe"
var _timer := 0.0
var _cooldown := 0.0
var _special_cd := 2.0
var _throw_cd := 1.0
var _dodge_cd := 0.0
var _hit_done := false
var _dir := Vector3.ZERO
var _wander_to := Vector3.ZERO
var _carry: Node
var _rng := RandomNumberGenerator.new()


## Aplica arma y tipo: {"weapon": clave, "ai": clave} (ver rat_profiles.gd).
func setup_profile(profile: Dictionary) -> void:
	weapon_key = profile.get("weapon", "")
	ai_key = profile.get("ai", "balanced")
	_weapon = Profiles.weapon(weapon_key)
	var a := Profiles.archetype(ai_key)
	max_health = 45.0 * float(a.health)
	chase_speed = 1.7 * float(a.speed)
	wander_speed = 0.7 * minf(float(a.speed), 1.3)
	attack_range = _weapon.range
	attack_damage = float(_weapon.damage) * float(a.get("damage", 1.0))
	attack_knockback = _weapon.knockback
	attack_cooldown = float(_weapon.cooldown) * float(a.get("cooldown", 1.0))
	attack_hit_time = _weapon.hit_time
	attack_duration = _weapon.duration
	_attack_clip = _weapon.clip
	dodge_chance = a.dodge
	armor = a.armor
	special = a.special
	health = max_health


func _ready() -> void:
	_rng.seed = hash(name)
	home = global_position
	health = max_health
	add_to_group("rats")
	_carry = model.find_child("PropCarry", true, false)
	_new_wander()
	if target and target.has_method("get_combat"):
		target.get_combat().attack_started.connect(_on_player_attack)


func _speed(base: float) -> float:
	return base * (1.35 if enraged > 0.0 else 1.0)


func _behave(delta: float) -> void:
	_cooldown -= delta
	_special_cd -= delta
	_throw_cd -= delta
	_dodge_cd -= delta
	enraged -= delta
	_timer += delta
	var dist := INF
	var to := Vector3.ZERO
	if target and target.has_method("is_targetable") and target.is_targetable():
		to = target.global_position - global_position
		to.y = 0.0
		dist = to.length()
	# El brazo suelta la pose de agarre mientras usa el arma.
	if _carry:
		_carry.weight = 0.0 if state in [State.ATTACK, State.THROW, State.CHARGE, State.POUNCE, State.DODGE, State.DEAD] else 1.0
	match state:
		State.WANDER:
			if walk_to(_wander_to, wander_speed) < 0.5 or _timer > 6.0:
				_new_wander()
			if dist < detect_range:
				_go(State.CHASE)
				if special == "rally":
					_special_cd = minf(_special_cd, 0.6)
		State.CHASE:
			_chase(dist, to, delta)
		State.ATTACK:
			face(to, delta)
			if not _hit_done and _timer >= attack_hit_time:
				_hit_done = true
				_try_hit(attack_range + 0.35, attack_damage, attack_knockback)
			if _timer >= attack_duration:
				_cooldown = attack_cooldown * (0.65 if enraged > 0.0 else 1.0)
				_go(State.CHASE)
		State.DODGE:
			_wanted = _dir * 6.5
			if _timer >= 0.32:
				hurtbox.monitorable = true
				_dodge_cd = 1.4
				_go(State.CHASE)
		State.THROW:
			face(to, delta)
			if not _hit_done and _timer >= 0.33:
				_hit_done = true
				_throw_stone(dist)
			if _timer >= 0.6:
				_throw_cd = _weapon.get("throw_cooldown", 2.6)
				_go(State.CHASE)
		State.WINDUP:
			# Embestida: toma impulso mirando al jugador y fija la dirección.
			face(to, delta)
			if _timer >= 0.6:
				_dir = to.normalized() if dist < INF else facing()
				velocity = _dir * 7.5
				_go(State.CHARGE)
		State.CHARGE:
			_wanted = _dir * 7.5
			face(_dir, delta)
			if not _hit_done and dist < 1.45:
				_hit_done = true
				_try_hit(1.6, attack_damage * 1.3, 11.0)
			if _timer >= 1.3 or _hit_done or (_timer > 0.25 and hspeed() < 1.5):
				_special_cd = 6.0
				_go(State.RECOVER)
		State.POUNCE:
			_wanted = _dir
			if not _hit_done and dist < 1.35:
				_hit_done = true
				_try_hit(1.5, attack_damage * 1.1, attack_knockback + 2.0)
			if _timer > 0.2 and is_on_floor():
				_special_cd = 5.0
				_go(State.RECOVER)
		State.RALLY:
			if not _hit_done and _timer >= 0.4:
				_hit_done = true
				for r in get_tree().get_nodes_in_group("rats"):
					if r != self and not r.is_dead() and r.global_position.distance_to(global_position) < 18.0:
						r.enrage(7.0)
			if _timer >= 1.0:
				_special_cd = 14.0
				_go(State.CHASE)
		State.RECOVER:
			if _timer >= 0.7:
				_go(State.CHASE)
		State.DEAD:
			if _timer >= respawn_time:
				_respawn()


func _chase(dist: float, to: Vector3, _delta: float) -> void:
	if dist > lose_range:
		_go(State.WANDER)
		return
	var can_throw: bool = _weapon.has("throw_damage")
	if special == "rally" and _special_cd <= 0.0 and dist < 13.0:
		_go(State.RALLY)
		animator.play_action("howl")
		return
	if special == "charge" and _special_cd <= 0.0 and dist > 4.0 and dist < 10.0:
		_go(State.WINDUP)
		animator.play_action("howl", 1.6)
		return
	if special == "pounce" and _special_cd <= 0.0 and dist > 3.2 and dist < 7.0 and is_on_floor():
		var flight := 0.55
		_dir = to / flight
		velocity = Vector3(_dir.x, 5.5, _dir.z)
		model.rotation.y = atan2(to.x, to.z)
		_go(State.POUNCE)
		return
	if can_throw and _throw_cd <= 0.0:
		var r: Array = _weapon.throw_range
		if dist >= r[0] and dist <= r[1]:
			_go(State.THROW)
			animator.play_action("throw")
			return
	if dist <= attack_range and _cooldown <= 0.0:
		_go(State.ATTACK)
		animator.play_action(_attack_clip, 1.25 if enraged > 0.0 else 1.0)
		return
	if special == "keep_away":
		# Mantiene la distancia de tiro: se aleja si el jugador se acerca.
		if dist < 5.0:
			walk_to(global_position - to.normalized() * 3.0, _speed(chase_speed))
		elif dist > 9.0:
			walk_to(target.global_position, _speed(chase_speed))
		else:
			face(to, _delta)
		return
	if dist > attack_range * 0.8:
		walk_to(target.global_position, _speed(chase_speed))
	else:
		face(to, _delta)


func _try_hit(reach: float, damage: float, knockback: float) -> void:
	if target == null or not target.has_method("is_targetable") or not target.is_targetable():
		return
	var to := target.global_position - global_position
	to.y = 0.0
	# Debe seguir cerca y al frente (el golpe se puede esquivar).
	if to.length() <= reach and facing().dot(to.normalized()) > 0.3:
		target.take_damage({"damage": damage, "knockback": to.normalized() * knockback, "attacker": self, "weapon": weapon_key})


func _throw_stone(dist: float) -> void:
	if dist == INF:
		return
	throws += 1
	var hand := global_position + Vector3.UP * 1.45 + facing() * 0.4
	var flight := clampf(dist / 13.0, 0.45, 1.0)
	last_stone = ThrownStone.launch(get_parent(), hand, target.global_position + Vector3.UP * 0.9, flight, target,
			_weapon.get("throw_damage", 9.0), self)


## El jugador empezó un golpe: si está cerca y mirándola, puede esquivarlo.
func _on_player_attack(_attack: String, _step: int, _context: String, _critical: bool) -> void:
	if not state in [State.CHASE, State.ATTACK, State.RECOVER] or _dodge_cd > 0.0 or stun > 0.0 or not is_on_floor():
		return
	var away := global_position - target.global_position
	away.y = 0.0
	if away.length() > 2.6 or _rng.randf() >= dodge_chance:
		return
	# Salto lateral y un poco hacia atrás; intocable mientras dura.
	var side := away.normalized().cross(Vector3.UP) * (1.0 if _rng.randf() < 0.5 else -1.0)
	_dir = (side + away.normalized() * 0.5).normalized()
	velocity = _dir * 6.5
	hurtbox.set_deferred("monitorable", false)
	animator.cancel_action()
	dodges += 1
	_go(State.DODGE)


## Furia (grito de una rata vieja): más rápida y golpea más seguido.
func enrage(seconds: float) -> void:
	enraged = maxf(enraged, seconds)


func _animate(_delta: float) -> void:
	match state:
		State.DEAD:
			animator.set_locomotion("death", 1.0)
			return
		State.DODGE:
			animator.set_locomotion("dodge_roll", 1.2)
			return
		State.POUNCE:
			animator.set_locomotion("pounce", 1.0)
			return
		State.CHARGE:
			animator.set_locomotion("run", 1.15)
			return
	var s := hspeed()
	if s > 0.2:
		animator.set_locomotion("zombie_walk", clampf(s / 1.4, 0.5, 2.4))
	else:
		animator.set_locomotion("zombie_idle", 1.0)


func take_hit(hit: Dictionary) -> void:
	if state == State.DEAD or state == State.DODGE:
		return
	health -= hit.damage
	if armor and health > 0.0:
		# No retrocede ni se interrumpe: solo acusa el golpe.
		velocity += hit.knockback * 0.15
		hit_received.emit(hit)
	else:
		super.take_hit(hit)
		if state in [State.ATTACK, State.THROW, State.WINDUP, State.RALLY]:
			_go(State.CHASE) # el golpe interrumpe lo que estaba haciendo
	if health <= 0.0:
		_die()


func is_dead() -> bool:
	return state == State.DEAD


func _die() -> void:
	_go(State.DEAD)
	animator.cancel_action()
	hurtbox.set_deferred("monitorable", false)
	set_collision_layer_value(1, false)
	stun = 0.0
	enraged = 0.0


func _respawn() -> void:
	global_position = home
	velocity = Vector3.ZERO
	health = max_health
	hurtbox.monitorable = true
	set_collision_layer_value(1, true)
	_go(State.WANDER)


func _go(next: State) -> void:
	state = next
	_timer = 0.0
	_hit_done = false


func _new_wander() -> void:
	_timer = 0.0
	var a := _rng.randf() * TAU
	_wander_to = home + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.5, 6.0)
