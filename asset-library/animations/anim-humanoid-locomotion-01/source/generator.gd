extends RefCounted
## Set de locomoción y combate para rig-humanoid-01.
##
## Locomoción: idle, walk, run, jump, double_jump_flip, fall,
##             landing_light, landing, landing_heavy (aterrizajes según impacto),
##             crouch_idle, crouch_walk, slide, dodge_roll,
##             zombie_idle, zombie_walk, death (mobs), drive_sit (conducir),
##             interact, wave, turn_180 (gestos e interacción),
##             attention (firme: guardia de pie, inmóvil).
## Golpes fuertes y remates: hook, elbow, knee, backfist, roundhouse, hammer,
##             sweep, shoulder_charge, dive_kick.
## Ratas:     swing (arma larga), stab (cuchillo), throw (piedra), howl (grito),
##             pounce (salto de ataque).
## Combate:    punch_right, punch_left, kick, critical_strike, hit_reaction,
##             run_punch, air_punch, air_spin_kick, slide_kick, rising_uppercut,
##             claw_swipe (mobs).
##
## Cada clip es una función de pose (grados por hueso + desplazamiento de Hips)
## muestreada en keys con interpolación cúbica. Los ciclos usan funciones
## (_gait); los one-shots usan poses clave interpoladas (_keys). Solo hay pistas
## de rotación por hueso y posición de Hips: sirve para cualquier personaje del rig.
## Las rotaciones del flip y los giros van en Hips: son visuales, el controlador
## del jugador nunca rota.
##
## Ejes (reposo con identidad, personaje mirando a +Z, izquierda = +X):
##   X negativo en piernas/brazos = hacia adelante; X positivo en rodillas = flexión.
##   X negativo en antebrazos = flexión del codo hacia adelante.
##   Z positivo en LeftUpperArm/LeftUpperLeg = abrir hacia afuera (Right: negativo).
##   Y positivo en Chest/Hips = girar el hombro derecho hacia adelante.
##   X positivo en Spine/Chest/Hips = inclinarse adelante (Hips 360° = mortal adelante).

const Rig := preload("res://asset-library/characters/rig-humanoid-01/source/generator.gd")

## Velocidad (m/s) a la que cada ciclo no patina con speed_scale = 1.
const WALK_NATIVE_SPEED := 4.0
const RUN_NATIVE_SPEED := 8.0
const CROUCH_NATIVE_SPEED := 2.0
const ZOMBIE_NATIVE_SPEED := 1.4

## [nombre, duración, loop, keys]
const CLIPS := [
	["idle", 4.0, true, 17],
	["walk", 0.85, true, 17],
	["run", 0.6, true, 17],
	["jump", 0.45, false, 10],
	["double_jump_flip", 0.5, false, 21],
	["fall", 0.6, true, 9],
	["landing_light", 0.18, false, 6],
	["landing", 0.3, false, 8],
	["landing_heavy", 0.45, false, 10],
	["crouch_idle", 2.0, true, 9],
	["crouch_walk", 0.9, true, 13],
	["slide", 0.5, true, 7],
	["dodge_roll", 0.4, false, 17],
	["punch_right", 0.32, false, 9],
	["punch_left", 0.36, false, 9],
	["kick", 0.5, false, 11],
	["critical_strike", 0.55, false, 23],
	["hit_reaction", 0.35, false, 8],
	["run_punch", 0.4, false, 9],
	["air_punch", 0.35, false, 9],
	["air_spin_kick", 0.45, false, 19],
	["slide_kick", 0.4, false, 9],
	["rising_uppercut", 0.42, false, 10],
	["zombie_idle", 2.4, true, 9],
	["zombie_walk", 1.2, true, 17],
	["claw_swipe", 0.65, false, 11],
	["death", 0.9, false, 10],
	["drive_sit", 2.0, true, 7],
	["interact", 0.7, false, 9],
	["wave", 1.2, false, 13],
	["turn_180", 0.4, false, 9],
	["hook", 0.46, false, 11],
	["elbow", 0.36, false, 9],
	["knee", 0.44, false, 11],
	["backfist", 0.42, false, 19],
	["roundhouse", 0.6, false, 15],
	["hammer", 0.62, false, 13],
	["sweep", 0.55, false, 21],
	["shoulder_charge", 0.5, false, 9],
	["dive_kick", 0.5, false, 9],
	["swing", 0.78, false, 13],
	["stab", 0.42, false, 9],
	["throw", 0.6, false, 11],
	["howl", 1.0, false, 13],
	["pounce", 0.5, true, 5],
	["attention", 4.0, true, 9],
]

const BONES := [
	"Hips", "Spine", "Chest", "Neck", "Head",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
]

## Guardia de combate: base de todos los golpes en el suelo.
const GUARD := {
	"Spine": Vector3(8, 0, 0), "Head": Vector3(-6, 0, 0),
	"LeftUpperArm": Vector3(-45, 0, -6), "LeftLowerArm": Vector3(-105, 0, 0),
	"RightUpperArm": Vector3(-45, 0, 6), "RightLowerArm": Vector3(-105, 0, 0),
	"LeftUpperLeg": Vector3(-8, 0, 4), "LeftLowerLeg": Vector3(14, 0, 0), "LeftFoot": Vector3(-6, 0, 0),
	"RightUpperLeg": Vector3(6, 0, -4), "RightLowerLeg": Vector3(12, 0, 0), "RightFoot": Vector3(-6, 0, 0),
	"hips_offset": Vector3(0, -0.03, 0),
}

## Postura zombie: encorvado, cabeza adelantada, brazos colgando hacia adelante.
const HUNCH := {
	"Spine": Vector3(26, 0, 0), "Chest": Vector3(12, 0, 0), "Neck": Vector3(-18, 0, 0), "Head": Vector3(-14, 0, 0),
	"LeftUpperArm": Vector3(-62, 0, 12), "RightUpperArm": Vector3(-58, 0, -12),
	"LeftLowerArm": Vector3(-25, 0, 0), "RightLowerArm": Vector3(-30, 0, 0),
	"LeftHand": Vector3(25, 0, 0), "RightHand": Vector3(25, 0, 0),
	"LeftUpperLeg": Vector3(-14, 0, 5), "RightUpperLeg": Vector3(-14, 0, -5),
	"LeftLowerLeg": Vector3(26, 0, 0), "RightLowerLeg": Vector3(26, 0, 0),
	"LeftFoot": Vector3(-12, 0, 0), "RightFoot": Vector3(-12, 0, 0),
	"hips_offset": Vector3(0, -0.07, 0),
}

## Agachado: muslos 70° adelante, rodillas 110°, pies planos; Hips baja 0.35 m
## para que los pies sigan en el suelo (calculado con el largo de los huesos).
const CROUCH := {
	"Spine": Vector3(22, 0, 0), "Head": Vector3(-16, 0, 0),
	"LeftUpperArm": Vector3(-35, 0, 8), "LeftLowerArm": Vector3(-75, 0, 0),
	"RightUpperArm": Vector3(-35, 0, -8), "RightLowerArm": Vector3(-75, 0, 0),
	"LeftUpperLeg": Vector3(-70, 0, 6), "LeftLowerLeg": Vector3(110, 0, 0), "LeftFoot": Vector3(-40, 0, 0),
	"RightUpperLeg": Vector3(-70, 0, -6), "RightLowerLeg": Vector3(110, 0, 0), "RightFoot": Vector3(-40, 0, 0),
	"hips_offset": Vector3(0, -0.35, 0),
}

## Deslizamiento: muy bajo, pierna delantera extendida, trasera plegada con la
## rodilla en el suelo, torso inclinado hacia atrás y una mano rozando el piso.
const SLIDE := {
	"Spine": Vector3(-22, 0, 0), "Chest": Vector3(-6, 0, 0), "Head": Vector3(14, 0, 0),
	"LeftUpperLeg": Vector3(-70, 0, 4), "LeftLowerLeg": Vector3(15, 0, 0), "LeftFoot": Vector3(-25, 0, 0),
	"RightUpperLeg": Vector3(30, 0, -6), "RightLowerLeg": Vector3(120, 0, 0), "RightFoot": Vector3(-20, 0, 0),
	"LeftUpperArm": Vector3(-60, 0, 25), "LeftLowerArm": Vector3(-40, 0, 0),
	"RightUpperArm": Vector3(25, 0, -35), "RightLowerArm": Vector3(-10, 0, 0),
	"hips_offset": Vector3(0, -0.45, 0),
}

## Pose aérea recogida (base de los ataques en el aire).
const AIR := {
	"Spine": Vector3(6, 0, 0),
	"LeftUpperArm": Vector3(-40, 0, 30), "LeftLowerArm": Vector3(-70, 0, 0),
	"RightUpperArm": Vector3(-40, 0, -30), "RightLowerArm": Vector3(-70, 0, 0),
	"LeftUpperLeg": Vector3(-45, 0, 4), "LeftLowerLeg": Vector3(70, 0, 0),
	"RightUpperLeg": Vector3(-15, 0, -4), "RightLowerLeg": Vector3(40, 0, 0),
	"LeftFoot": Vector3(10, 0, 0), "RightFoot": Vector3(15, 0, 0),
}


static func build_library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for c in CLIPS:
		lib.add_animation(c[0], _clip(c[0], c[1], c[2], c[3]))
	return lib


static func _clip(clip: String, length: float, loop: bool, keys: int) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var skel := Rig.SKELETON_NAME + ":"
	var tracks := {}
	for bone in BONES:
		var t := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(t, skel + bone)
		anim.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
		tracks[bone] = t
	var hips_t := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hips_t, skel + "Hips")
	anim.track_set_interpolation_type(hips_t, Animation.INTERPOLATION_CUBIC)
	var hips_rest := Rig.rest_position("Hips")

	# En loops la última key repite la primera para cerrar el ciclo sin salto.
	for k in keys:
		var u := k / float(keys - 1)
		var time := u * length
		var pose := _pose(clip, u)
		for bone in BONES:
			var deg: Vector3 = pose.get(bone, Vector3.ZERO)
			anim.rotation_track_insert_key(tracks[bone], time, Quaternion.from_euler(deg * PI / 180.0))
		anim.position_track_insert_key(hips_t, time, hips_rest + pose.get("hips_offset", Vector3.ZERO))
	return anim


## Pose en grados por hueso para la fase u ∈ [0, 1] del clip.
static func _pose(clip: String, u: float) -> Dictionary:
	var ph := u * TAU
	match clip:
		"idle":
			# Vivo y asimétrico: respira (dos ciclos), cambia el peso de una pierna a
			# la otra (un ciclo) y la cabeza mira alrededor con calma.
			var b := sin(ph * 2.0)
			var sway := sin(ph)
			return {
				"Hips": Vector3(0, 2.0 * sway, 2.5 * sway),
				"Spine": Vector3(1.5 * b, -1.5 * sway, -2.0 * sway),
				"Chest": Vector3(2.0 * b, 3.0 * sin(ph + 0.6), -1.0 * sway),
				"Head": Vector3(-1.0 * b + 2.0 * sin(ph * 2.0 + 1.0), 7.0 * sin(ph + 1.2), 1.5 * sway),
				"LeftUpperArm": Vector3(2 + 1.5 * b, 0, 7 + 1.5 * b + 1.5 * sway),
				"RightUpperArm": Vector3(2 - 1.5 * b, 0, -7 - 1.5 * b + 1.5 * sway),
				"LeftLowerArm": Vector3(-12 - 3.0 * b, 0, 0),
				"RightLowerArm": Vector3(-14 + 3.0 * b, 0, 0),
				"LeftHand": Vector3(0, 0, 4.0 * b), "RightHand": Vector3(0, 0, -4.0 * b),
				# Las piernas compensan la inclinación de la cadera: los pies no se mueven.
				"LeftUpperLeg": Vector3(-3.0 * maxf(-sway, 0.0), 0, 2 - 2.5 * sway),
				"RightUpperLeg": Vector3(-3.0 * maxf(sway, 0.0), 0, -2 - 2.5 * sway),
				"LeftLowerLeg": Vector3(6.0 * maxf(-sway, 0.0), 0, 0),
				"RightLowerLeg": Vector3(6.0 * maxf(sway, 0.0), 0, 0),
				"LeftFoot": Vector3(-3.0 * maxf(-sway, 0.0), 0, 0), "RightFoot": Vector3(-3.0 * maxf(sway, 0.0), 0, 0),
				"hips_offset": Vector3(0.02 * sway, -0.006 * (1.0 - b), 0),
			}
		"walk":
			# Relajado: poca inclinación, brazos sueltos.
			return _gait(ph, 26.0, 32.0, 20.0, 10.0, 0.03, 3.0, 0.0)
		"run":
			# Atlético: agachado, torso adelante, rodillas y codos muy flexionados.
			return _gait(ph, 48.0, 85.0, 45.0, 85.0, 0.07, 18.0, -0.08)
		"jump":
			# Impulso: agacharse → extensión total (brazos arriba, puntas) → recoger.
			return _keys(u, [
				[0.0, {"Spine": Vector3(18, 0, 0), "LeftUpperArm": Vector3(35, 0, 8), "RightUpperArm": Vector3(35, 0, -8),
					"LeftUpperLeg": Vector3(-28, 0, 3), "RightUpperLeg": Vector3(-28, 0, -3),
					"LeftLowerLeg": Vector3(55, 0, 0), "RightLowerLeg": Vector3(55, 0, 0),
					"LeftFoot": Vector3(-27, 0, 0), "RightFoot": Vector3(-27, 0, 0), "hips_offset": Vector3(0, -0.14, 0)}],
				[0.22, {"Spine": Vector3(-6, 0, 0), "Head": Vector3(-8, 0, 0),
					"LeftUpperArm": Vector3(-150, 0, 18), "RightUpperArm": Vector3(-150, 0, -18),
					"LeftLowerArm": Vector3(-15, 0, 0), "RightLowerArm": Vector3(-15, 0, 0),
					"LeftUpperLeg": Vector3(6, 0, 2), "RightUpperLeg": Vector3(10, 0, -2),
					"LeftLowerLeg": Vector3(4, 0, 0), "RightLowerLeg": Vector3(8, 0, 0),
					"LeftFoot": Vector3(35, 0, 0), "RightFoot": Vector3(35, 0, 0), "hips_offset": Vector3(0, 0.03, 0)}],
				[1.0, AIR.merged({"LeftUpperArm": Vector3(-60, 0, 40), "RightUpperArm": Vector3(-60, 0, -40)}, true)],
			])
		"double_jump_flip":
			# Mortal hacia adelante: Hips gira 360° en X con el cuerpo recogido.
			var spin := smoothstep(0.05, 0.9, u) * 360.0
			var tuck := sin(clampf(u / 0.95, 0.0, 1.0) * PI)
			return {
				"Hips": Vector3(spin, 0, 0),
				"Spine": Vector3(25 * tuck, 0, 0), "Head": Vector3(20 * tuck, 0, 0),
				"LeftUpperArm": Vector3(-70 * tuck, 0, 15), "RightUpperArm": Vector3(-70 * tuck, 0, -15),
				"LeftLowerArm": Vector3(-80 * tuck, 0, 0), "RightLowerArm": Vector3(-80 * tuck, 0, 0),
				"LeftUpperLeg": Vector3(-110 * tuck, 0, 4), "RightUpperLeg": Vector3(-110 * tuck, 0, -4),
				"LeftLowerLeg": Vector3(130 * tuck, 0, 0), "RightLowerLeg": Vector3(130 * tuck, 0, 0),
				"hips_offset": Vector3(0, 0.15 * tuck, 0),
			}
		"fall":
			# La gravedad levanta los brazos y deja colgar las piernas.
			var f := sin(ph)
			return {
				"Spine": Vector3(-4, 0, 0), "Head": Vector3(-8, 0, 0),
				"LeftUpperArm": Vector3(-20, 0, 78 + 8 * f), "RightUpperArm": Vector3(-20, 0, -78 + 8 * f),
				"LeftLowerArm": Vector3(-25 - 8 * f, 0, 0), "RightLowerArm": Vector3(-25 + 8 * f, 0, 0),
				"LeftUpperLeg": Vector3(-25 + 6 * f, 0, 5), "LeftLowerLeg": Vector3(40, 0, 0),
				"RightUpperLeg": Vector3(10 - 6 * f, 0, -5), "RightLowerLeg": Vector3(28, 0, 0),
				"LeftFoot": Vector3(12, 0, 0), "RightFoot": Vector3(18, 0, 0),
			}
		"landing_light":
			# Caída corta o aterrizaje corriendo: una flexión breve.
			var c := sin(u * PI)
			return {"Spine": Vector3(8 * c, 0, 0), "LeftUpperLeg": Vector3(-16 * c, 0, 2), "RightUpperLeg": Vector3(-16 * c, 0, -2),
				"LeftLowerLeg": Vector3(32 * c, 0, 0), "RightLowerLeg": Vector3(32 * c, 0, 0),
				"LeftFoot": Vector3(-16 * c, 0, 0), "RightFoot": Vector3(-16 * c, 0, 0),
				"LeftUpperArm": Vector3(-8 * c, 0, 8 + 10 * c), "RightUpperArm": Vector3(-8 * c, 0, -8 - 10 * c),
				"hips_offset": Vector3(0, -0.08 * c, 0)}
		"landing_heavy":
			# Caída alta o tras un ataque aéreo: aterrizaje en tres apoyos y recuperación.
			var down := {"Spine": Vector3(42, 0, 0), "Chest": Vector3(8, 0, 0), "Head": Vector3(-34, 0, 0),
				"LeftUpperLeg": Vector3(-80, 0, 10), "LeftLowerLeg": Vector3(115, 0, 0), "LeftFoot": Vector3(-35, 0, 0),
				"RightUpperLeg": Vector3(-20, 0, -12), "RightLowerLeg": Vector3(125, 0, 0), "RightFoot": Vector3(-10, 0, 0),
				"RightUpperArm": Vector3(-55, 0, -20), "RightLowerArm": Vector3(-8, 0, 0),
				"LeftUpperArm": Vector3(-10, 0, 55), "LeftLowerArm": Vector3(-30, 0, 0),
				"hips_offset": Vector3(0, -0.4, 0.02)}
			return _keys(u, [[0.0, down], [0.55, down], [1.0, {}]])
		"crouch_idle":
			var b := sin(ph)
			return CROUCH.merged({"Spine": Vector3(22 + 1.5 * b, 0, 0),
				"hips_offset": Vector3(0, -0.35 - 0.006 * b, 0)}, true)
		"crouch_walk":
			# Paso corto agachado: la base del agachado más una marcha pequeña.
			var pose := CROUCH.duplicate()
			var s := sin(ph)
			for side in [[1.0, "Left"], [-1.0, "Right"]]:
				var sl: float = s * side[0]
				var cl: float = cos(ph) * side[0]
				var thigh := -62.0 - 16.0 * sl
				var knee := 100.0 + 22.0 * pow(0.5 + 0.5 * cl, 2.0)
				pose[side[1] + "UpperLeg"] = Vector3(thigh, 0, 6 * side[0])
				pose[side[1] + "LowerLeg"] = Vector3(knee, 0, 0)
				pose[side[1] + "Foot"] = Vector3(-(thigh + knee), 0, 0)
				pose[side[1] + "UpperArm"] = Vector3(-35 + 12 * sl, 0, 8 * side[0])
			pose["Spine"] = Vector3(24, 5 * s, 0)
			pose["hips_offset"] = Vector3(0, -0.32 + 0.015 * cos(2.0 * ph), 0)
			return pose
		"slide":
			# Pose baja estable con una vibración mínima del roce.
			var v := sin(ph * 2.0)
			return SLIDE.merged({"Head": Vector3(14 + 2 * v, 0, 0), "RightUpperArm": Vector3(25 + 3 * v, 0, -35)}, true)
		"dodge_roll":
			# Voltereta hacia adelante, baja y recogida.
			var spin := smoothstep(0.05, 0.85, u) * 360.0
			var tuck := sin(clampf(u, 0.0, 1.0) * PI)
			return {
				"Hips": Vector3(spin, 0, 0),
				"Spine": Vector3(35 * tuck, 0, 0), "Head": Vector3(30 * tuck, 0, 0),
				"LeftUpperArm": Vector3(-80 * tuck, 0, 20), "RightUpperArm": Vector3(-80 * tuck, 0, -20),
				"LeftLowerArm": Vector3(-70 * tuck, 0, 0), "RightLowerArm": Vector3(-70 * tuck, 0, 0),
				"LeftUpperLeg": Vector3(-115 * tuck, 0, 4), "RightUpperLeg": Vector3(-115 * tuck, 0, -4),
				"LeftLowerLeg": Vector3(135 * tuck, 0, 0), "RightLowerLeg": Vector3(135 * tuck, 0, 0),
				"hips_offset": Vector3(0, -0.45 * tuck, 0),
			}
		"landing":
			# Rodillas flexionadas que absorben el impacto y recuperación corta.
			var c := 1.0 - smoothstep(0.0, 1.0, u)
			return {
				"Spine": Vector3(24 * c, 0, 0), "Chest": Vector3(6 * c, 0, 0), "Head": Vector3(-16 * c, 0, 0),
				"LeftUpperArm": Vector3(-30 * c, 0, 6 + 25 * c), "RightUpperArm": Vector3(-30 * c, 0, -6 - 25 * c),
				"LeftLowerArm": Vector3(-10 - 25 * c, 0, 0), "RightLowerArm": Vector3(-10 - 25 * c, 0, 0),
				"LeftUpperLeg": Vector3(-55 * c, 0, 3), "LeftLowerLeg": Vector3(95 * c, 0, 0), "LeftFoot": Vector3(-40 * c, 0, 0),
				"RightUpperLeg": Vector3(-55 * c, 0, -3), "RightLowerLeg": Vector3(95 * c, 0, 0), "RightFoot": Vector3(-40 * c, 0, 0),
				"hips_offset": Vector3(0, -0.25 * c, 0.04 * c),
			}
		"interact":
			# Interacción genérica (abrir, tomar, pulsar): se inclina y estira la mano
			# derecha al frente; anticipa, sostiene un instante y vuelve.
			var reach := {"Spine": Vector3(12, -8, 0), "Chest": Vector3(6, -14, 0), "Head": Vector3(-8, 6, 0),
				"RightUpperArm": Vector3(-78, 6, 0), "RightLowerArm": Vector3(-18, 0, 0), "RightHand": Vector3(-10, 0, 0),
				"LeftUpperArm": Vector3(14, 0, 8), "LeftLowerArm": Vector3(-20, 0, 0),
				"LeftUpperLeg": Vector3(-8, 0, 0), "LeftLowerLeg": Vector3(12, 0, 0), "hips_offset": Vector3(0, -0.03, 0.03)}
			var ready := {"Chest": Vector3(0, 8, 0), "RightUpperArm": Vector3(10, 0, -6), "RightLowerArm": Vector3(-70, 0, 0)}
			return _keys(u, [[0.0, {}], [0.22, ready], [0.5, reach], [0.68, reach], [1.0, {}]])
		"wave":
			# Saludo: brazo derecho arriba y dos vaivenes del antebrazo; el peso va a la
			# pierna izquierda y la cabeza se ladea.
			var sway := sin(u * TAU * 2.0) * 22.0
			var up := {"Spine": Vector3(0, 0, -4), "Chest": Vector3(0, -6, -3), "Head": Vector3(0, 0, 8),
				"RightUpperArm": Vector3(-20, 0, -122), "RightLowerArm": Vector3(0, 0, -34 + sway), "RightHand": Vector3(0, 0, sway * 0.4),
				"LeftUpperArm": Vector3(4, 0, 6), "hips_offset": Vector3(0.02, 0, 0)}
			return _keys(u, [[0.0, {}], [0.16, up], [0.84, up], [1.0, {}]])
		"turn_180":
			# Media vuelta en el lugar: el torso lidera, la cadera sigue y los brazos
			# se abren para equilibrar. (El giro real del cuerpo lo hace el controlador.)
			var wind := {"Spine": Vector3(4, 16, 0), "Chest": Vector3(0, 26, 0), "Head": Vector3(0, 30, 0), "Hips": Vector3(0, 10, 0),
				"LeftUpperArm": Vector3(-14, 0, 22), "RightUpperArm": Vector3(18, 0, -18), "LeftLowerArm": Vector3(-30, 0, 0),
				"RightLowerArm": Vector3(-30, 0, 0), "LeftUpperLeg": Vector3(-14, 0, 6), "LeftLowerLeg": Vector3(28, 0, 0),
				"hips_offset": Vector3(0, -0.05, 0)}
			return _keys(u, [[0.0, {}], [0.4, wind], [1.0, {}]])
		"punch_right":
			# Recto de derecha: carga breve hacia atrás, extensión con giro de cadera
			# y paso adelante, un rebote corto y vuelta a guardia.
			var load_r := GUARD.merged({"Spine": Vector3(6, -8, 0), "Chest": Vector3(0, -14, 0), "Hips": Vector3(0, -5, 0),
				"RightUpperArm": Vector3(-34, 0, 12), "RightLowerArm": Vector3(-130, 0, 0), "hips_offset": Vector3(0, -0.04, -0.02)}, true)
			var hit_r := GUARD.merged({"Spine": Vector3(12, 12, 0), "Chest": Vector3(0, 30, 0), "Hips": Vector3(0, 10, 0),
				"Head": Vector3(-6, -22, 0), "RightUpperArm": Vector3(-90, 10, 0), "RightLowerArm": Vector3(-2, 0, 0),
				"LeftUpperArm": Vector3(-50, 0, -2), "LeftLowerArm": Vector3(-118, 0, 0),
				"RightUpperLeg": Vector3(14, 0, -4), "RightLowerLeg": Vector3(16, 0, 0), "RightFoot": Vector3(-18, 0, 0),
				"LeftUpperLeg": Vector3(-16, 0, 4), "LeftLowerLeg": Vector3(22, 0, 0), "hips_offset": Vector3(0, -0.05, 0.06)}, true)
			var back_r := GUARD.merged({"Chest": Vector3(0, -6, 0), "RightUpperArm": Vector3(-50, 0, 8), "RightLowerArm": Vector3(-116, 0, 0)}, true)
			return _keys(u, [[0.0, GUARD], [0.18, load_r], [0.38, hit_r], [0.54, hit_r], [0.8, back_r], [1.0, GUARD]])
		"punch_left":
			# Gancho de izquierda: más giro, el codo doblado y el peso al otro pie.
			var load_l := GUARD.merged({"Spine": Vector3(6, 10, 0), "Chest": Vector3(0, 18, 0), "Hips": Vector3(0, 6, 0),
				"LeftUpperArm": Vector3(-46, 0, 32), "LeftLowerArm": Vector3(-95, 0, 0), "hips_offset": Vector3(0, -0.04, -0.02)}, true)
			var hit_l := GUARD.merged({"Spine": Vector3(12, -16, 0), "Chest": Vector3(0, -38, 0), "Hips": Vector3(0, -12, 0),
				"Head": Vector3(-6, 26, 0), "LeftUpperArm": Vector3(-84, -34, 0), "LeftLowerArm": Vector3(-58, 0, 0),
				"RightUpperArm": Vector3(-50, 0, 2), "RightLowerArm": Vector3(-118, 0, 0),
				"LeftUpperLeg": Vector3(12, 0, 4), "LeftLowerLeg": Vector3(16, 0, 0), "LeftFoot": Vector3(-18, 0, 0),
				"RightUpperLeg": Vector3(-12, 0, -4), "RightLowerLeg": Vector3(20, 0, 0), "hips_offset": Vector3(0, -0.05, 0.05)}, true)
			var back_l := GUARD.merged({"Chest": Vector3(0, 6, 0), "LeftUpperArm": Vector3(-50, 0, -8), "LeftLowerArm": Vector3(-116, 0, 0)}, true)
			return _keys(u, [[0.0, GUARD], [0.2, load_l], [0.43, hit_l], [0.6, hit_l], [0.82, back_l], [1.0, GUARD]])
		"kick":
			# Patada frontal de derecha: recoger, extender con la cadera, sostener y
			# volver. El pie de apoyo se empina y los brazos equilibran.
			var chamber := GUARD.merged({"Spine": Vector3(-6, 0, 0), "Hips": Vector3(0, -10, 0),
				"RightUpperLeg": Vector3(-88, 0, -4), "RightLowerLeg": Vector3(112, 0, 0), "RightFoot": Vector3(-20, 0, 0),
				"LeftLowerLeg": Vector3(22, 0, 0), "LeftUpperArm": Vector3(-30, 0, 30), "RightUpperArm": Vector3(-20, 0, -24)}, true)
			var extend := GUARD.merged({"Spine": Vector3(-20, 0, 0), "Chest": Vector3(-4, 8, 0), "Head": Vector3(14, 0, 0), "Hips": Vector3(-6, -15, 0),
				"RightUpperLeg": Vector3(-96, 0, -6), "RightLowerLeg": Vector3(2, 0, 0), "RightFoot": Vector3(-38, 0, 0),
				"LeftUpperLeg": Vector3(4, 0, 4), "LeftLowerLeg": Vector3(8, 0, 0), "LeftFoot": Vector3(18, 0, 0),
				"LeftUpperArm": Vector3(-25, 0, 52), "LeftLowerArm": Vector3(-55, 0, 0),
				"RightUpperArm": Vector3(24, 0, -34), "RightLowerArm": Vector3(-40, 0, 0),
				"hips_offset": Vector3(0, 0.02, 0.02)}, true)
			return _keys(u, [[0.0, GUARD], [0.26, chamber], [0.42, extend], [0.62, extend], [0.8, chamber], [1.0, GUARD]])
		"hook":
			# Gancho abierto de derecha: el brazo viaja en arco horizontal con todo el torso.
			var wind := GUARD.merged({"Spine": Vector3(6, -12, 0), "Chest": Vector3(0, -30, 0), "Hips": Vector3(0, -8, 0),
				"Head": Vector3(-6, 24, 0), "RightUpperArm": Vector3(-30, 0, -72), "RightLowerArm": Vector3(-85, 0, 0),
				"hips_offset": Vector3(0, -0.05, -0.03)}, true)
			var hit := GUARD.merged({"Spine": Vector3(12, 18, 0), "Chest": Vector3(0, 46, 0), "Hips": Vector3(0, 16, 0),
				"Head": Vector3(-6, -34, 0), "RightUpperArm": Vector3(0, 55, -84), "RightLowerArm": Vector3(-85, 0, 0),
				"LeftUpperArm": Vector3(-52, 0, -8), "LeftLowerArm": Vector3(-120, 0, 0),
				"RightUpperLeg": Vector3(10, 0, -4), "RightLowerLeg": Vector3(18, 0, 0), "RightFoot": Vector3(-20, 0, 0),
				"hips_offset": Vector3(0, -0.05, 0.06)}, true)
			var through := hit.merged({"Chest": Vector3(0, 60, 0), "Head": Vector3(-6, -44, 0), "RightUpperArm": Vector3(0, 85, -84)}, true)
			return _keys(u, [[0.0, GUARD], [0.22, wind], [0.42, hit], [0.6, through], [1.0, GUARD]])
		"elbow":
			# Codazo de izquierda entrando con un paso corto.
			var wind := GUARD.merged({"Chest": Vector3(0, 18, 0), "LeftUpperArm": Vector3(-40, 0, 30), "LeftLowerArm": Vector3(-140, 0, 0)}, true)
			var hit := GUARD.merged({"Spine": Vector3(16, -16, 0), "Chest": Vector3(0, -42, 0), "Hips": Vector3(0, -12, 0),
				"Head": Vector3(-8, 30, 0), "LeftUpperArm": Vector3(-94, -38, 0), "LeftLowerArm": Vector3(-146, 0, 0),
				"RightUpperArm": Vector3(-30, 0, -20), "RightLowerArm": Vector3(-110, 0, 0),
				"LeftUpperLeg": Vector3(-30, 0, 3), "LeftLowerLeg": Vector3(34, 0, 0), "LeftFoot": Vector3(-4, 0, 0),
				"RightUpperLeg": Vector3(18, 0, -3), "RightLowerLeg": Vector3(14, 0, 0), "RightFoot": Vector3(-20, 0, 0),
				"hips_offset": Vector3(0, -0.07, 0.1)}, true)
			return _keys(u, [[0.0, GUARD], [0.16, wind], [0.38, hit], [0.56, hit], [1.0, GUARD]])
		"knee":
			# Rodillazo: las manos agarran arriba y tiran hacia abajo mientras sube la rodilla.
			var grab := GUARD.merged({"Spine": Vector3(8, 0, 0), "LeftUpperArm": Vector3(-98, 0, 10), "RightUpperArm": Vector3(-98, 0, -10),
				"LeftLowerArm": Vector3(-36, 0, 0), "RightLowerArm": Vector3(-36, 0, 0),
				"RightUpperLeg": Vector3(16, 0, -4), "RightLowerLeg": Vector3(30, 0, 0)}, true)
			var hit := GUARD.merged({"Spine": Vector3(-14, 0, 0), "Chest": Vector3(-4, 0, 0), "Head": Vector3(10, 0, 0),
				"LeftUpperArm": Vector3(-40, 0, 14), "RightUpperArm": Vector3(-40, 0, -14),
				"LeftLowerArm": Vector3(-98, 0, 0), "RightLowerArm": Vector3(-98, 0, 0),
				"RightUpperLeg": Vector3(-114, 0, -4), "RightLowerLeg": Vector3(130, 0, 0), "RightFoot": Vector3(22, 0, 0),
				"LeftUpperLeg": Vector3(4, 0, 4), "LeftLowerLeg": Vector3(4, 0, 0), "LeftFoot": Vector3(24, 0, 0),
				"hips_offset": Vector3(0, 0.05, 0.06)}, true)
			return _keys(u, [[0.0, GUARD], [0.18, grab], [0.4, hit], [0.58, hit], [1.0, GUARD]])
		"backfist":
			# Revés girando: una vuelta completa con el brazo derecho extendido al costado.
			var spin := smoothstep(0.05, 0.8, u) * 360.0
			var ext := smoothstep(0.2, 0.38, u) * (1.0 - smoothstep(0.66, 0.9, u))
			return _blend(GUARD.merged({"Hips": Vector3(0, spin, 0)}, true), {
				"Hips": Vector3(0, spin, 0), "Spine": Vector3(4, 0, -8), "Chest": Vector3(0, -18, 0), "Head": Vector3(-4, -30, 0),
				"RightUpperArm": Vector3(-8, 0, -90), "RightLowerArm": Vector3(-6, 0, 0),
				"LeftUpperArm": Vector3(-50, 0, -6), "LeftLowerArm": Vector3(-120, 0, 0),
				"LeftUpperLeg": Vector3(-12, 0, 10), "LeftLowerLeg": Vector3(22, 0, 0),
				"RightUpperLeg": Vector3(8, 0, -12), "RightLowerLeg": Vector3(16, 0, 0),
				"hips_offset": Vector3(0, -0.05, 0),
			}, ext)
		"roundhouse":
			# Patada circular alta: carga girando al revés, la cadera abre y la pierna
			# derecha barre a la altura de la cabeza; el torso cae al lado contrario.
			var wind := GUARD.merged({"Hips": Vector3(0, -30, 0), "Chest": Vector3(0, -12, 0), "Head": Vector3(-6, 36, 0),
				"hips_offset": Vector3(0, -0.06, 0)}, true)
			var chamber := GUARD.merged({"Hips": Vector3(0, 50, 0), "Spine": Vector3(0, 0, 12), "Head": Vector3(-4, -40, 0),
				"RightUpperLeg": Vector3(-70, 0, -50), "RightLowerLeg": Vector3(115, 0, 0), "LeftLowerLeg": Vector3(16, 0, 0),
				"LeftUpperArm": Vector3(-30, 0, 40), "RightUpperArm": Vector3(-30, 0, -30)}, true)
			var hit := GUARD.merged({"Hips": Vector3(0, 100, 0), "Spine": Vector3(0, 0, 28), "Chest": Vector3(0, -22, 6), "Head": Vector3(0, -56, -12),
				"RightUpperLeg": Vector3(-15, 0, -104), "RightLowerLeg": Vector3(4, 0, 0), "RightFoot": Vector3(-32, 0, 0),
				"LeftUpperLeg": Vector3(0, 0, 6), "LeftLowerLeg": Vector3(10, 0, 0), "LeftFoot": Vector3(20, 0, 0),
				"LeftUpperArm": Vector3(-20, 0, 64), "LeftLowerArm": Vector3(-40, 0, 0),
				"RightUpperArm": Vector3(-30, 0, -52), "RightLowerArm": Vector3(-50, 0, 0), "hips_offset": Vector3(0, 0.03, 0)}, true)
			var through := hit.merged({"Hips": Vector3(0, 118, 0), "RightUpperLeg": Vector3(-30, 0, -96)}, true)
			return _keys(u, [[0.0, GUARD], [0.2, wind], [0.34, chamber], [0.46, hit], [0.63, through], [0.82, chamber.merged({"Hips": Vector3(0, 40, 0)}, true)], [1.0, GUARD]])
		"hammer":
			# Martillo a dos manos: se estira hacia arriba y descarga con todo el cuerpo.
			var rise := {"Spine": Vector3(-18, 0, 0), "Chest": Vector3(-8, 0, 0), "Head": Vector3(-14, 0, 0),
				"LeftUpperArm": Vector3(-168, 0, 8), "RightUpperArm": Vector3(-168, 0, -8),
				"LeftLowerArm": Vector3(-30, 0, 0), "RightLowerArm": Vector3(-30, 0, 0),
				"LeftFoot": Vector3(28, 0, 0), "RightFoot": Vector3(28, 0, 0), "hips_offset": Vector3(0, 0.07, 0)}
			var smash := {"Spine": Vector3(46, 0, 0), "Chest": Vector3(14, 0, 0), "Head": Vector3(-30, 0, 0),
				"LeftUpperArm": Vector3(-56, 0, -6), "RightUpperArm": Vector3(-56, 0, 6),
				"LeftLowerArm": Vector3(-8, 0, 0), "RightLowerArm": Vector3(-8, 0, 0),
				"LeftUpperLeg": Vector3(-48, 0, 6), "RightUpperLeg": Vector3(-48, 0, -6),
				"LeftLowerLeg": Vector3(78, 0, 0), "RightLowerLeg": Vector3(78, 0, 0),
				"LeftFoot": Vector3(-30, 0, 0), "RightFoot": Vector3(-30, 0, 0), "hips_offset": Vector3(0, -0.2, 0.05)}
			return _keys(u, [[0.0, GUARD], [0.32, rise], [0.52, smash], [0.72, smash], [1.0, GUARD]])
		"sweep":
			# Barrido bajo: una vuelta completa casi sentado, con la pierna derecha
			# extendida al costado y una mano en el suelo.
			var spin := smoothstep(0.1, 0.8, u) * 360.0
			var ext := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.78, 1.0, u))
			var base := _blend(CROUCH, GUARD, smoothstep(0.75, 1.0, u))
			base["Hips"] = Vector3(0, spin, 0)
			return _blend(base, {
				"Hips": Vector3(0, spin, 0), "Spine": Vector3(34, 0, 10), "Head": Vector3(-22, 0, 0),
				"LeftUpperLeg": Vector3(-100, 0, 8), "LeftLowerLeg": Vector3(140, 0, 0), "LeftFoot": Vector3(-40, 0, 0),
				"RightUpperLeg": Vector3(-20, 0, -80), "RightLowerLeg": Vector3(6, 0, 0), "RightFoot": Vector3(-20, 0, 0),
				"LeftUpperArm": Vector3(-70, 0, 20), "LeftLowerArm": Vector3(-20, 0, 0),
				"RightUpperArm": Vector3(-10, 0, -62), "RightLowerArm": Vector3(-20, 0, 0),
				"hips_offset": Vector3(0, -0.46, 0),
			}, ext)
		"shoulder_charge":
			# Embestida: zancada larga con el hombro izquierdo por delante y la cabeza escondida.
			var stride := {"Spine": Vector3(18, 0, 0), "Head": Vector3(-10, 0, 0),
				"LeftUpperLeg": Vector3(-40, 0, 2), "LeftLowerLeg": Vector3(30, 0, 0),
				"RightUpperLeg": Vector3(28, 0, -2), "RightLowerLeg": Vector3(45, 0, 0),
				"LeftUpperArm": Vector3(-30, 0, 8), "LeftLowerArm": Vector3(-100, 0, 0),
				"RightUpperArm": Vector3(20, 0, -10), "RightLowerArm": Vector3(-70, 0, 0), "hips_offset": Vector3(0, -0.08, 0)}
			var ram := {"Spine": Vector3(38, -20, 0), "Chest": Vector3(6, -32, 0), "Head": Vector3(-28, 34, 0),
				"LeftUpperLeg": Vector3(-52, 0, 2), "LeftLowerLeg": Vector3(52, 0, 0),
				"RightUpperLeg": Vector3(36, 0, -2), "RightLowerLeg": Vector3(28, 0, 0), "RightFoot": Vector3(-24, 0, 0),
				"LeftUpperArm": Vector3(-22, 20, -8), "LeftLowerArm": Vector3(-124, 0, 0),
				"RightUpperArm": Vector3(34, 0, -22), "RightLowerArm": Vector3(-58, 0, 0), "hips_offset": Vector3(0, -0.15, 0.05)}
			return _keys(u, [[0.0, stride], [0.22, ram], [0.7, ram], [1.0, stride]])
		"dive_kick":
			# Patada en picada: el cuerpo se echa atrás y la pierna derecha apunta al objetivo.
			var dive := {"Hips": Vector3(-26, 0, 0), "Spine": Vector3(10, 0, 0), "Head": Vector3(16, 0, 0),
				"RightUpperLeg": Vector3(-26, 0, -3), "RightLowerLeg": Vector3(2, 0, 0), "RightFoot": Vector3(30, 0, 0),
				"LeftUpperLeg": Vector3(-96, 0, 5), "LeftLowerLeg": Vector3(122, 0, 0), "LeftFoot": Vector3(10, 0, 0),
				"LeftUpperArm": Vector3(30, 0, 52), "RightUpperArm": Vector3(40, 0, -42),
				"LeftLowerArm": Vector3(-20, 0, 0), "RightLowerArm": Vector3(-20, 0, 0)}
			return _keys(u, [[0.0, AIR], [0.2, dive], [0.92, dive], [1.0, AIR]])
		"critical_strike":
			# Patada giratoria: una vuelta completa de Hips con la pierna extendida al costado.
			var spin := smoothstep(0.08, 0.75, u) * 360.0
			var ext := smoothstep(0.25, 0.42, u) * (1.0 - smoothstep(0.7, 0.92, u))
			var base := GUARD.merged({"Hips": Vector3(0, spin, 0)}, true)
			return _blend(base, {
				"Hips": Vector3(0, spin, 0), "Spine": Vector3(-10, 0, 18), "Head": Vector3(0, 0, -10),
				"RightUpperLeg": Vector3(-20, 0, -80), "RightLowerLeg": Vector3(8, 0, 0), "RightFoot": Vector3(-30, 0, 0),
				"LeftLowerLeg": Vector3(22, 0, 0),
				"LeftUpperArm": Vector3(-10, 0, 70), "RightUpperArm": Vector3(-10, 0, -55),
				"LeftLowerArm": Vector3(-30, 0, 0), "RightLowerArm": Vector3(-40, 0, 0),
				"hips_offset": Vector3(0, 0.02, 0),
			}, ext)
		"hit_reaction":
			# Sacudida hacia atrás y recuperación.
			var hit := {"Spine": Vector3(-24, 6, 0), "Chest": Vector3(-12, 10, 0), "Head": Vector3(-28, -12, 6),
				"LeftUpperArm": Vector3(24, 0, 42), "RightUpperArm": Vector3(16, 0, -30),
				"LeftLowerArm": Vector3(-36, 0, 0), "RightLowerArm": Vector3(-50, 0, 0),
				"LeftUpperLeg": Vector3(12, 0, 4), "LeftLowerLeg": Vector3(18, 0, 0),
				"RightUpperLeg": Vector3(-10, 0, -4), "RightLowerLeg": Vector3(26, 0, 0), "hips_offset": Vector3(0, -0.04, -0.08)}
			# Encaja el golpe, se dobla hacia adelante al recuperar y vuelve.
			var recoil := {"Spine": Vector3(10, 0, 0), "Head": Vector3(8, 0, 0), "LeftUpperArm": Vector3(-10, 0, 14), "RightUpperArm": Vector3(-10, 0, -14),
				"LeftLowerLeg": Vector3(10, 0, 0), "RightLowerLeg": Vector3(10, 0, 0), "hips_offset": Vector3(0, -0.03, -0.02)}
			return _keys(u, [[0.0, {}], [0.18, hit], [0.6, recoil], [1.0, {}]])
		"run_punch":
			# Golpe con impulso: zancada y torso lanzados hacia adelante.
			var stride := {"Spine": Vector3(18, 0, 0), "Head": Vector3(-10, 0, 0),
				"LeftUpperLeg": Vector3(-40, 0, 2), "LeftLowerLeg": Vector3(30, 0, 0),
				"RightUpperLeg": Vector3(28, 0, -2), "RightLowerLeg": Vector3(45, 0, 0),
				"LeftUpperArm": Vector3(30, 0, 12), "LeftLowerArm": Vector3(-80, 0, 0),
				"RightUpperArm": Vector3(-45, 0, -8), "RightLowerArm": Vector3(-110, 0, 0), "hips_offset": Vector3(0, -0.08, 0)}
			var hit := stride.merged({"Spine": Vector3(24, 12, 0), "Chest": Vector3(0, 26, 0),
				"RightUpperArm": Vector3(-95, 10, 0), "RightLowerArm": Vector3(-4, 0, 0),
				"LeftUpperArm": Vector3(40, 0, 15)}, true)
			return _keys(u, [[0.0, stride], [0.35, hit], [0.6, hit], [1.0, stride]])
		"air_punch":
			# Golpe en el aire hacia abajo y adelante, piernas recogidas.
			var hit := AIR.merged({"Chest": Vector3(10, 24, 0),
				"RightUpperArm": Vector3(-75, 8, 0), "RightLowerArm": Vector3(-5, 0, 0),
				"LeftUpperArm": Vector3(-30, 0, 45)}, true)
			return _keys(u, [[0.0, AIR], [0.35, hit], [0.6, hit], [1.0, AIR]])
		"air_spin_kick":
			# Patada giratoria aérea: vuelta en Y con la pierna derecha extendida.
			var spin := smoothstep(0.05, 0.8, u) * 360.0
			var ext := smoothstep(0.15, 0.35, u) * (1.0 - smoothstep(0.75, 0.95, u))
			var base := AIR.merged({"Hips": Vector3(0, spin, 0)}, true)
			return _blend(base, {
				"Hips": Vector3(0, spin, 0), "Spine": Vector3(0, 0, 20),
				"RightUpperLeg": Vector3(-25, 0, -85), "RightLowerLeg": Vector3(6, 0, 0),
				"LeftUpperLeg": Vector3(-60, 0, 5), "LeftLowerLeg": Vector3(90, 0, 0),
				"LeftUpperArm": Vector3(-20, 0, 80), "RightUpperArm": Vector3(-20, 0, -40),
			}, ext)
		"zombie_idle":
			var b := sin(ph)
			return HUNCH.merged({"Spine": Vector3(26 + 3 * b, 4 * sin(ph * 2.0), 0), "Head": Vector3(-14, 10 * sin(ph), 6 * b),
				"LeftUpperArm": Vector3(-62 + 6 * b, 0, 12), "RightUpperArm": Vector3(-58 - 6 * b, 0, -12)}, true)
		"zombie_walk":
			# Paso arrastrado y cojo, con balanceo lateral.
			var pose := HUNCH.duplicate()
			var s := sin(ph)
			for side in [[1.0, "Left"], [-1.0, "Right"]]:
				var sl: float = s * side[0]
				var cl: float = cos(ph) * side[0]
				var thigh := -14.0 - 20.0 * sl
				var knee := 22.0 + 30.0 * pow(0.5 + 0.5 * cl, 2.0)
				pose[side[1] + "UpperLeg"] = Vector3(thigh, 0, 5 * side[0])
				pose[side[1] + "LowerLeg"] = Vector3(knee, 0, 0)
				pose[side[1] + "Foot"] = Vector3(-(thigh + knee) * 0.5, 0, 0)
				pose[side[1] + "UpperArm"] = Vector3(-60 + 8 * sl, 0, 12 * side[0])
			pose["Hips"] = Vector3(0, -8 * s, 7 * s)
			pose["Spine"] = Vector3(28, 6 * s, -5 * s)
			pose["Head"] = Vector3(-14, -8 * s, 10 * s)
			pose["hips_offset"] = Vector3(0, -0.07 + 0.03 * absf(s), 0)
			return pose
		"claw_swipe":
			# Zarpazo de derecha: levantar, cruzar en diagonal y recuperar.
			var up := HUNCH.merged({"Chest": Vector3(0, -22, 0), "RightUpperArm": Vector3(-150, 0, -40), "RightLowerArm": Vector3(-50, 0, 0)}, true)
			var hit := HUNCH.merged({"Spine": Vector3(36, 18, 0), "Chest": Vector3(10, 30, 0),
				"RightUpperArm": Vector3(-70, 45, 10), "RightLowerArm": Vector3(-8, 0, 0)}, true)
			return _keys(u, [[0.0, HUNCH], [0.35, up], [0.55, hit], [0.7, hit], [1.0, HUNCH]])
		"swing":
			# Golpe con arma larga (bate, fierro, bastón): la sube sobre el hombro y
			# descarga en diagonal con todo el torso. Impacto a los 0,43 s.
			var up := HUNCH.merged({"Spine": Vector3(8, -18, 0), "Chest": Vector3(-6, -28, 0), "Head": Vector3(-10, 30, 0),
				"RightUpperArm": Vector3(-165, 0, -24), "RightLowerArm": Vector3(-78, 0, 0),
				"LeftUpperArm": Vector3(-70, 0, 20), "hips_offset": Vector3(0, -0.04, -0.04)}, true)
			var hit := HUNCH.merged({"Spine": Vector3(40, 20, 0), "Chest": Vector3(12, 36, 0), "Head": Vector3(-24, -30, 0),
				"RightUpperArm": Vector3(-58, 32, 6), "RightLowerArm": Vector3(-8, 0, 0),
				"LeftUpperArm": Vector3(-20, 0, 30), "RightUpperLeg": Vector3(8, 0, -5), "LeftUpperLeg": Vector3(-34, 0, 5),
				"LeftLowerLeg": Vector3(40, 0, 0), "hips_offset": Vector3(0, -0.12, 0.08)}, true)
			return _keys(u, [[0.0, HUNCH], [0.38, up], [0.56, hit], [0.74, hit], [1.0, HUNCH]])
		"stab":
			# Puñalada corta y rápida con un paso adelante. Impacto a los 0,2 s.
			var back := HUNCH.merged({"Chest": Vector3(12, -22, 0), "RightUpperArm": Vector3(-20, 0, -22), "RightLowerArm": Vector3(-112, 0, 0)}, true)
			var thrust := HUNCH.merged({"Spine": Vector3(32, 14, 0), "Chest": Vector3(10, 32, 0), "Head": Vector3(-20, -24, 0),
				"RightUpperArm": Vector3(-84, 8, 0), "RightLowerArm": Vector3(-6, 0, 0),
				"LeftUpperLeg": Vector3(-36, 0, 5), "LeftLowerLeg": Vector3(40, 0, 0), "RightUpperLeg": Vector3(10, 0, -5),
				"hips_offset": Vector3(0, -0.1, 0.1)}, true)
			return _keys(u, [[0.0, HUNCH], [0.24, back], [0.48, thrust], [0.68, thrust], [1.0, HUNCH]])
		"throw":
			# Lanzamiento por sobre el hombro: se echa atrás y suelta a los 0,33 s.
			var cock := HUNCH.merged({"Spine": Vector3(-4, -22, 0), "Chest": Vector3(-8, -32, 0), "Head": Vector3(-6, 40, 0),
				"RightUpperArm": Vector3(-150, 0, -42), "RightLowerArm": Vector3(-84, 0, 0),
				"LeftUpperArm": Vector3(-80, 0, 10), "LeftLowerArm": Vector3(-10, 0, 0), "hips_offset": Vector3(0, -0.04, -0.05)}, true)
			var release := HUNCH.merged({"Spine": Vector3(36, 20, 0), "Chest": Vector3(10, 38, 0), "Head": Vector3(-22, -34, 0),
				"RightUpperArm": Vector3(-72, 20, 0), "RightLowerArm": Vector3(-8, 0, 0), "RightHand": Vector3(30, 0, 0),
				"LeftUpperArm": Vector3(10, 0, 30), "hips_offset": Vector3(0, -0.1, 0.06)}, true)
			return _keys(u, [[0.0, HUNCH], [0.36, cock], [0.55, release], [0.72, release], [1.0, HUNCH]])
		"howl":
			# Grito: se yergue, abre los brazos y sacude la cabeza hacia el cielo.
			var shake := sin(u * TAU * 5.0) * 5.0
			var cry := {"Spine": Vector3(-18, 0, 0), "Chest": Vector3(-12, 0, 0), "Neck": Vector3(-14, 0, 0), "Head": Vector3(-30, shake, 0),
				"LeftUpperArm": Vector3(-24, 0, 72), "RightUpperArm": Vector3(-24, 0, -72),
				"LeftLowerArm": Vector3(-46, 0, 0), "RightLowerArm": Vector3(-46, 0, 0),
				"LeftUpperLeg": Vector3(-10, 0, 10), "RightUpperLeg": Vector3(-10, 0, -10),
				"LeftLowerLeg": Vector3(20, 0, 0), "RightLowerLeg": Vector3(20, 0, 0), "hips_offset": Vector3(0, -0.04, 0)}
			return _keys(u, [[0.0, HUNCH], [0.25, cry], [0.78, cry], [1.0, HUNCH]])
		"pounce":
			# Salto de ataque: cuerpo tendido, garras adelante, piernas recogidas atrás.
			var f := sin(ph)
			return {"Hips": Vector3(34, 0, 0), "Spine": Vector3(12, 0, 0), "Head": Vector3(-36, 0, 0),
				"LeftUpperArm": Vector3(-128 + 6 * f, 0, 16), "RightUpperArm": Vector3(-128 - 6 * f, 0, -16),
				"LeftLowerArm": Vector3(-30, 0, 0), "RightLowerArm": Vector3(-30, 0, 0),
				"LeftHand": Vector3(-30, 0, 0), "RightHand": Vector3(-30, 0, 0),
				"LeftUpperLeg": Vector3(20, 0, 8), "RightUpperLeg": Vector3(34, 0, -8),
				"LeftLowerLeg": Vector3(80, 0, 0), "RightLowerLeg": Vector3(96, 0, 0), "hips_offset": Vector3(0, 0.1, 0)}
		"death":
			# Cae de espaldas y queda tendido.
			var t := smoothstep(0.0, 0.85, u)
			return _blend(HUNCH, {"Hips": Vector3(-82, 0, 8), "Spine": Vector3(-10, 0, 0), "Head": Vector3(-20, 25, 0),
				"LeftUpperArm": Vector3(-20, 0, 80), "RightUpperArm": Vector3(-30, 0, -70),
				"LeftUpperLeg": Vector3(-30, 0, 10), "RightUpperLeg": Vector3(-5, 0, -8), "LeftLowerLeg": Vector3(40, 0, 0),
				"hips_offset": Vector3(0, -0.72, -0.3)}, t)
		"attention":
			# Firme (guardia de palacio): talones juntos, pecho afuera, mentón alto y
			# brazos pegados al cuerpo; solo respira.
			var b := sin(ph)
			return {"Spine": Vector3(-2.0 + 0.6 * b, 0, 0), "Chest": Vector3(-3.0 + 0.8 * b, 0, 0), "Head": Vector3(-4.0 - 0.4 * b, 0, 0),
				"LeftUpperArm": Vector3(0, 0, 3), "RightUpperArm": Vector3(0, 0, -3),
				"LeftLowerArm": Vector3(-4, 0, 0), "RightLowerArm": Vector3(-4, 0, 0),
				"LeftUpperLeg": Vector3(0, 0, -2.5), "RightUpperLeg": Vector3(0, 0, 2.5),
				"LeftFoot": Vector3(0, 10, 0), "RightFoot": Vector3(0, -10, 0),
				"hips_offset": Vector3(0, -0.002 * (1.0 - b), 0)}
		"drive_sit":
			# Sentado al volante, algo reclinado; respiración mínima.
			var b := sin(ph)
			return {"Spine": Vector3(-18 + b, 0, 0), "Head": Vector3(14, 0, 0),
				"LeftUpperLeg": Vector3(-86, 0, 6), "RightUpperLeg": Vector3(-86, 0, -6),
				"LeftLowerLeg": Vector3(80, 0, 0), "RightLowerLeg": Vector3(80, 0, 0),
				"LeftFoot": Vector3(-4, 0, 0), "RightFoot": Vector3(-4, 0, 0),
				"LeftUpperArm": Vector3(-58, 0, 10), "RightUpperArm": Vector3(-58, 0, -10),
				"LeftLowerArm": Vector3(-38, 0, 0), "RightLowerArm": Vector3(-38, 0, 0),
				"hips_offset": Vector3(0, -0.45, 0.02)}
		"slide_kick":
			# Barrida desde el deslizamiento: la pierna delantera sube y golpea bajo.
			var kick := SLIDE.merged({"LeftUpperLeg": Vector3(-95, 0, 8), "LeftLowerLeg": Vector3(0, 0, 0),
				"LeftFoot": Vector3(-40, 0, 0), "Spine": Vector3(-30, 0, 0), "Chest": Vector3(0, -15, 0)}, true)
			return _keys(u, [[0.0, SLIDE], [0.35, kick], [0.6, kick], [1.0, SLIDE]])
		"rising_uppercut":
			# Contraataque desde agachado: se incorpora con un gancho ascendente.
			var top := GUARD.merged({"Spine": Vector3(-10, 10, 0), "Chest": Vector3(0, 24, 0), "Head": Vector3(-14, 0, 0),
				"RightUpperArm": Vector3(-150, 8, 0), "RightLowerArm": Vector3(-55, 0, 0),
				"LeftUpperLeg": Vector3(0, 0, 4), "LeftLowerLeg": Vector3(2, 0, 0), "LeftFoot": Vector3(20, 0, 0),
				"RightUpperLeg": Vector3(8, 0, -4), "RightLowerLeg": Vector3(4, 0, 0), "RightFoot": Vector3(25, 0, 0),
				"hips_offset": Vector3(0, 0.03, 0)}, true)
			return _keys(u, [[0.0, CROUCH], [0.4, top], [0.6, top], [1.0, GUARD]])
	return {}


## Interpola linealmente (con suavizado) entre poses clave [[u, pose], ...].
static func _keys(u: float, keys: Array) -> Dictionary:
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if u <= b[0]:
			var t := smoothstep(0.0, 1.0, (u - a[0]) / maxf(b[0] - a[0], 0.0001))
			return _blend(a[1], b[1], t)
	return keys[-1][1]


## Mezcla dos poses (huesos ausentes = 0).
static func _blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a.keys() + b.keys():
		out[k] = a.get(k, Vector3.ZERO).lerp(b.get(k, Vector3.ZERO), t)
	return out


## Ciclo de marcha/carrera. ph: fase [0, TAU). La pierna izquierda va adelante
## cuando sin(ph) > 0; los brazos van en contrafase.
static func _gait(ph: float, leg: float, knee: float, arm: float, elbow: float,
		bob: float, lean: float, drop: float) -> Dictionary:
	var s := sin(ph)
	var pose := {
		"Spine": Vector3(lean * 0.6, 7.0 * s, -2.0 * s),
		"Chest": Vector3(lean * 0.4 + 1.5 * cos(2.0 * ph), -11.0 * s, -1.5 * s),
		# La cabeza compensa el giro del torso: la mirada queda quieta.
		"Head": Vector3(-lean * 0.7 - 1.5 * cos(2.0 * ph), 4.0 * s, 1.5 * s),
		# Rebote: más alto cuando las piernas pasan por la vertical (sin = 0).
		"hips_offset": Vector3(0, drop + bob * (cos(2.0 * ph) * 0.5 - 0.5), 0),
		"Hips": Vector3(0, -6.0 * s, 3.0 * s),
	}
	for side in [[1.0, "Left"], [-1.0, "Right"]]:
		var side_sign: float = side[0]
		var n: String = side[1]
		var sl := sin(ph) * side_sign # > 0: esta pierna va adelante
		var cl := cos(ph) * side_sign # > 0: esta pierna avanza (fase de vuelo)
		var thigh := -leg * sl
		var swing := pow(0.5 + 0.5 * cl, 2.0)
		var knee_bend := 6.0 + knee * swing + knee * 0.25 * maxf(-sl, 0.0)
		pose[n + "UpperLeg"] = Vector3(thigh, 0, 0)
		pose[n + "LowerLeg"] = Vector3(knee_bend, 0, 0)
		# Pie: talón al apoyar adelante, empuje de punta al quedar atrás.
		pose[n + "Foot"] = Vector3(-(thigh + knee_bend) * 0.45 + 6.0 * sl + 14.0 * maxf(-sl, 0.0) * maxf(cl, 0.0), 0, 0)
		var out := (7.0 + arm * 0.06 * absf(sl)) * side_sign
		pose[n + "UpperArm"] = Vector3(arm * sl, 0, out)
		# El antebrazo va con retraso respecto del brazo y la mano se suelta.
		pose[n + "LowerArm"] = Vector3(-elbow - arm * 0.35 * maxf(-sl, 0.0) - arm * 0.12 * cl, 0, 0)
		pose[n + "Hand"] = Vector3(8.0 * cl, 0, 0)
	return pose


# --- Hooks del exportador -----------------------------------------------------

## Maniquí del rig con las animaciones cargadas (preview).
static func build(_params := {}) -> Node3D:
	var root := Rig.build()
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	player.add_animation_library("", build_library())
	return root


static func preview_poses() -> Array:
	return [["run", 0.15], ["slide", 0.1], ["crouch_walk", 0.2], ["double_jump_flip", 0.22],
			["dodge_roll", 0.18], ["landing_heavy", 0.1], ["kick", 0.27], ["critical_strike", 0.3],
			["rising_uppercut", 0.2], ["hook", 0.2], ["elbow", 0.15], ["knee", 0.19], ["backfist", 0.2],
			["roundhouse", 0.3], ["hammer", 0.34], ["sweep", 0.25], ["shoulder_charge", 0.2], ["dive_kick", 0.2]]


static func export_resources(dir: String) -> Array:
	var path := dir.path_join("animations.tres")
	var err := ResourceSaver.save(build_library(), path)
	return ["animations.tres"] if err == OK else ["ERROR %s" % error_string(err)]
