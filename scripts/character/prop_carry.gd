extends SkeletonModifier3D
## Cómo un personaje LLEVA y USA lo que tiene en las manos. Corre después de la
## animación y antes del pelo: mezcla los huesos del brazo hacia una pose de
## agarre (café a media altura, carpeta contra el pecho, bate al hombro) y, cada
## tanto, hacia una pose de uso (tomar un sorbo, leer la planilla, mirar la hora).
##
## Lo instala character_kit.gd a partir de los accesorios de la ficha
## (character_props.gd define las poses). Quien controla al personaje puede:
##   weight = 0.0   soltar el agarre (p. ej. durante un golpe con ese brazo)
##   use_now()      forzar el gesto de uso
##   allow_use      permitir o no los gestos espontáneos

## Agarres: [{bones: {hueso: Quaternion}, use: {hueso: Quaternion}, use_time, every: [mín, máx]}]
var holds: Array = []
## Peso objetivo del agarre (0 = la animación manda; 1 = pose de agarre).
var weight := 1.0
var allow_use := true
## Gesto de uso en curso (índice de agarre) o -1.
var using := -1

var _w := 1.0
var _use_t := 0.0
var _timers: Array = []
var _still := 0.0
var _last_pos := Vector3.ZERO
var _last_usec := 0
var _rng := RandomNumberGenerator.new()


static func attach(skel: Skeleton3D, hold_specs: Array) -> Node:
	if hold_specs.is_empty():
		return null
	var mod: SkeletonModifier3D = load("res://scripts/character/prop_carry.gd").new()
	mod.name = "PropCarry"
	mod._rng.seed = hash(str(hold_specs.size()) + str(skel.get_bone_count()))
	for h in hold_specs:
		var entry := {"bones": {}, "use": {}, "use_time": float(h.get("use_time", 1.8)), "every": h.get("every", [5.0, 11.0])}
		for key in ["bones", "use"]:
			for bone in h.get(key, {}):
				var idx := skel.find_bone(bone)
				if idx >= 0:
					entry[key][idx] = Quaternion.from_euler((h[key][bone] as Vector3) * PI / 180.0)
		mod.holds.append(entry)
		mod._timers.append(mod._rng.randf_range(2.0, 6.0))
	skel.add_child(mod)
	return mod


func use_now(index := 0) -> void:
	if index < holds.size() and not holds[index].use.is_empty():
		using = index
		_use_t = 0.0


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _last_usec) / 1000000.0, 1.0 / 240.0, 1.0 / 20.0)
	_last_usec = now
	_w = move_toward(_w, weight, dt * 9.0)
	# Quieto un rato = buen momento para usar lo que lleva.
	var pos := skel.global_position
	_still = _still + dt if pos.distance_to(_last_pos) < 0.6 * dt else 0.0
	_last_pos = pos
	if using < 0 and allow_use and _w > 0.95 and _still > 0.5:
		for i in holds.size():
			if holds[i].use.is_empty():
				continue
			_timers[i] -= dt
			if _timers[i] <= 0.0:
				using = i
				_use_t = 0.0
				var every: Array = holds[i].every
				_timers[i] = _rng.randf_range(every[0], every[1])
				break
	var use_blend := 0.0
	if using >= 0:
		_use_t += dt
		var total: float = holds[using].use_time
		# Sube, sostiene y baja.
		use_blend = smoothstep(0.0, 0.45, _use_t) * (1.0 - smoothstep(total - 0.45, total, _use_t))
		if _use_t >= total or _w < 0.5:
			using = -1
	if _w <= 0.001:
		return
	for i in holds.size():
		var h: Dictionary = holds[i]
		var seen := {}
		for bone in h.bones:
			var q: Quaternion = h.bones[bone]
			if i == using and h.use.has(bone):
				q = q.slerp(h.use[bone], use_blend)
			skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(q, _w))
			seen[bone] = true
		if i == using:
			# Huesos que solo participan del uso (cabeza que se inclina a mirar).
			for bone in h.use:
				if not seen.has(bone):
					var cur := skel.get_bone_pose_rotation(bone)
					skel.set_bone_pose_rotation(bone, cur.slerp(cur * (h.use[bone] as Quaternion), use_blend * _w))
