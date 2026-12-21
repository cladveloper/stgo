extends SkeletonModifier3D
## Huesos dinámicos (pelo, mechones, cola): péndulos amortiguados que reaccionan
## al movimiento del personaje y chocan con esferas del cuerpo. Corre después de
## la animación (SkeletonModifier3D), así se suma a cualquier clip.
##
## Los huesos se llaman "Dyn_*" y no tienen pistas de animación. Cada uno apunta
## de su origen a una punta; se simula la punta en espacio mundo:
##   inercia (Verlet) + gravedad + resorte hacia la pose de reposo + colisiones,
## y el hueso rota para apuntar a ella. Uso desde un kit:
##   Dyn.add_bones(skel, specs)     antes de crear la malla con skin
##   Dyn.attach(skel, specs, colliders)   después
## spec: {name, parent, origin, tip (posiciones del modelo en reposo),
##        stiffness (1/s), damping (0–1), gravity (m/s²), limit (rad)}
## collider: {bone, center (posición del modelo en reposo), radius}

const PREFIX := "Dyn_"

## Mayor desvío actual de un hueso respecto de su reposo (rad). Para pruebas y
## depuración: Godot restaura las poses después de aplicar los modificadores,
## así que el giro no se puede leer del esqueleto.
var deflection := 0.0

var _chains: Array = []
var _colliders: Array = []
var _last_usec := 0


## Agrega los huesos dinámicos al esqueleto (reposo sin rotación, como el rig).
static func add_bones(skel: Skeleton3D, specs: Array) -> void:
	var origin := {}
	for s in specs:
		var idx := skel.add_bone(s.name)
		var parent := skel.find_bone(s.parent)
		skel.set_bone_parent(idx, parent)
		origin[s.name] = s.origin
		var parent_pos: Vector3 = origin[s.parent] if origin.has(s.parent) else skel.get_bone_global_rest(parent).origin
		skel.set_bone_rest(idx, Transform3D(Basis.IDENTITY, (s.origin as Vector3) - parent_pos))
	skel.reset_bone_poses()


static func attach(skel: Skeleton3D, specs: Array, colliders: Array) -> Node:
	if specs.is_empty():
		return null
	var mod: SkeletonModifier3D = load("res://scripts/character/bone_dynamics.gd").new()
	mod.name = "BoneDynamics"
	for s in specs:
		var bone := skel.find_bone(s.name)
		var dir: Vector3 = (s.tip as Vector3) - (s.origin as Vector3)
		mod._chains.append({"bone": bone, "parent": skel.get_bone_parent(bone), "rest_origin": skel.get_bone_rest(bone).origin,
				"rest_dir": dir.normalized(), "length": dir.length(), "stiffness": float(s.get("stiffness", 14.0)),
				"damping": float(s.get("damping", 0.12)), "gravity": float(s.get("gravity", 6.0)), "limit": float(s.get("limit", 1.1)),
				"tip": Vector3.ZERO, "prev": Vector3.ZERO, "ready": false})
	for c in colliders:
		var bone := skel.find_bone(c.bone)
		mod._colliders.append({"bone": bone, "center": (c.center as Vector3) - skel.get_bone_global_rest(bone).origin, "radius": float(c.radius)})
	skel.add_child(mod)
	return mod


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _last_usec) / 1000000.0, 1.0 / 240.0, 1.0 / 20.0)
	_last_usec = now
	var xf := skel.global_transform
	var scale := xf.basis.get_scale().y
	var spheres := []
	for c in _colliders:
		spheres.append([xf * (skel.get_bone_global_pose(c.bone) * (c.center as Vector3)), float(c.radius) * scale])
	deflection = 0.0
	for ch in _chains:
		var pg: Transform3D = xf * skel.get_bone_global_pose(ch.parent)
		var basis := pg.basis.orthonormalized()
		var origin: Vector3 = pg * (ch.rest_origin as Vector3)
		var rest_dir: Vector3 = basis * (ch.rest_dir as Vector3)
		var length: float = float(ch.length) * scale
		var target := origin + rest_dir * length
		var tip: Vector3 = ch.tip
		if not ch.ready or tip.distance_to(target) > length * 3.0:
			tip = target # primer cuadro o teletransporte: sin latigazo
			ch.prev = target
			ch.ready = true
		var vel: Vector3 = (tip - (ch.prev as Vector3)) * pow(1.0 - float(ch.damping), dt * 60.0)
		ch.prev = tip
		tip += vel + Vector3.DOWN * float(ch.gravity) * scale * dt * dt
		tip = tip.lerp(target, 1.0 - exp(-float(ch.stiffness) * dt))
		for s in spheres:
			var away: Vector3 = tip - (s[0] as Vector3)
			if away.length() < float(s[1]) and away.length() > 0.0001:
				tip = (s[0] as Vector3) + away.normalized() * float(s[1])
		var dir := (tip - origin).normalized()
		var angle := rest_dir.angle_to(dir)
		if angle > float(ch.limit):
			dir = rest_dir.slerp(dir, float(ch.limit) / angle).normalized()
		tip = origin + dir * length
		deflection = maxf(deflection, rest_dir.angle_to(dir))
		ch.tip = tip
		var local_dir := (basis.inverse() * dir).normalized()
		skel.set_bone_pose_rotation(ch.bone, Quaternion(ch.rest_dir as Vector3, local_dir))
