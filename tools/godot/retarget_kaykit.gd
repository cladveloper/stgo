extends SceneTree
## Retargeting de clips de KayKit (esqueleto de 41 huesos, reposo en T) al rig
## del juego (rig-humanoid-01, reposo con los brazos colgando).
##
## Uso (no necesita ventana):
##   $GODOT --headless --path . --script tools/godot/retarget_kaykit.gd -- \
##       --glb=res://asset-library/animations/anim-kaykit-gestures-01/source/kaykit/Mage.glb \
##       --clips=Cheer:kk_cheer,Sit_Floor_Idle:kk_sit_floor \
##       --out=res://asset-library/animations/anim-kaykit-gestures-01/animations.tres
##   --list   solo imprime los clips del GLB
## Al convertir compara, cuadro a cuadro, la dirección de brazos y piernas con
## el original e informa el error máximo (falla sobre 12°).
##
## Método (por cuadro, a 30 fps):
##   1. Rotación global de cada hueso de origen respecto de su reposo:
##        D = G_origen(t) · G_origen_reposo⁻¹
##   2. Corrección de pose de reposo en los brazos: el reposo del rig destino
##      (brazos abajo) equivale al origen con el brazo girado 90° desde la T, así
##      que  G_destino(t) = D · R⁻¹  con R = giro de ∓90° en Z por lado.
##   3. Rotación local = G_padre_destino⁻¹ · G_destino (el reposo del rig destino
##      no tiene rotaciones). Huesos sin par (Neck) quedan en identidad.
##   4. Posición de Hips: desplazamiento respecto del reposo, escalado por la
##      razón de alturas de cadera (0,92 / la del origen).
## Las pistas resultantes son las mismas de anim-humanoid-locomotion-01 (17
## rotaciones + posición de Hips): se pueden mezclar con cualquier clip.

const Rig := preload("res://asset-library/characters/rig-humanoid-01/source/generator.gd")

## Hueso del rig destino → hueso de KayKit.
const MAP := {
	"Hips": "hips", "Spine": "spine", "Chest": "chest", "Head": "head",
	"LeftUpperArm": "upperarm.l", "LeftLowerArm": "lowerarm.l", "LeftHand": "hand.l",
	"RightUpperArm": "upperarm.r", "RightLowerArm": "lowerarm.r", "RightHand": "hand.r",
	"LeftUpperLeg": "upperleg.l", "LeftLowerLeg": "lowerleg.l", "LeftFoot": "foot.l",
	"RightUpperLeg": "upperleg.r", "RightLowerLeg": "lowerleg.r", "RightFoot": "foot.r",
}
const FPS := 30.0
## Segmentos que se comparan con el original (hueso → hueso hijo) y tolerancia:
## las proporciones de los dos esqueletos difieren, así que no es exacto.
const SEGMENTS := [["LeftUpperArm", "LeftLowerArm"], ["LeftLowerArm", "LeftHand"], ["RightUpperArm", "RightLowerArm"], ["RightLowerArm", "RightHand"],
	["LeftUpperLeg", "LeftLowerLeg"], ["LeftLowerLeg", "LeftFoot"], ["RightUpperLeg", "RightLowerLeg"], ["RightLowerLeg", "RightFoot"]]
const MAX_ERROR_DEG := 12.0


func _initialize() -> void:
	_run.call_deferred()


func _arg(key: String, default := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.get_slice("=", 1)
	return default


func _run() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var glb := ProjectSettings.globalize_path(_arg("glb"))
	if doc.append_from_file(glb, state) != OK:
		printerr("[retarget] no se pudo leer ", glb)
		quit(1)
		return
	var scene: Node3D = doc.generate_scene(state)
	root.add_child(scene)
	var src: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	if OS.get_cmdline_user_args().has("--list"):
		print("[retarget] clips: ", ", ".join(ap.get_animation_list()))
		quit()
		return
	# Hueso de origen (tolerante a cómo Godot sanea los nombres con punto).
	var src_bone := {}
	for target in MAP:
		var idx := src.find_bone(MAP[target])
		if idx < 0:
			idx = src.find_bone(String(MAP[target]).replace(".", "_"))
		if idx < 0:
			printerr("[retarget] falta el hueso de origen ", MAP[target])
			quit(1)
			return
		src_bone[target] = idx
	var rest_inv := {}
	for target in MAP:
		rest_inv[target] = src.get_bone_global_rest(src_bone[target]).basis.orthonormalized().inverse()
	var hips_rest: Vector3 = src.get_bone_global_rest(src_bone["Hips"]).origin
	var hip_scale: float = Rig.rest_position("Hips").y / hips_rest.y
	var lib := AnimationLibrary.new()
	var failed := false
	for pair in _arg("clips").split(",", false):
		var src_name := pair.get_slice(":", 0)
		var out_name := pair.get_slice(":", 1) if pair.contains(":") else src_name.to_snake_case()
		if not ap.has_animation(src_name):
			printerr("[retarget] el GLB no tiene el clip ", src_name)
			quit(1)
			return
		var source := ap.get_animation(src_name)
		var anim := Animation.new()
		anim.length = source.length
		anim.loop_mode = source.loop_mode
		var prefix := Rig.SKELETON_NAME + ":"
		var tracks := {}
		for b in Rig.BONES:
			if b[0] == "Root":
				continue
			var t := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, prefix + String(b[0]))
			tracks[b[0]] = t
		var hips_t := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(hips_t, prefix + "Hips")
		var frames := int(ceil(source.length * FPS))
		var worst := 0.0
		ap.play(src_name)
		for f in frames + 1:
			var time := minf(f / FPS, source.length)
			ap.seek(time, true)
			src.force_update_all_bone_transforms()
			var global := {"Root": Basis.IDENTITY}
			for b in Rig.BONES:
				var bone: String = b[0]
				if bone == "Root":
					continue
				var parent: Basis = global[b[1]]
				var g := parent # sin par en el origen: sigue a su padre
				if MAP.has(bone):
					g = src.get_bone_global_pose(src_bone[bone]).basis.orthonormalized() * (rest_inv[bone] as Basis)
					if bone.contains("Arm") or bone.contains("Hand"):
						# Reposo en T → brazos abajo.
						g = g * Basis(Vector3(0, 0, 1), deg_to_rad(-90.0 if bone.begins_with("Left") else 90.0)).inverse()
				global[bone] = g
				anim.rotation_track_insert_key(tracks[bone], time, (parent.inverse() * g).get_rotation_quaternion())
			# Verificación: cada segmento del destino debe apuntar igual que el de origen.
			for seg in SEGMENTS:
				var from_src: Vector3 = src.get_bone_global_pose(src_bone[seg[0]]).origin
				var to_src: Vector3 = src.get_bone_global_pose(src_bone[seg[1]]).origin
				var rest_dir: Vector3 = (Rig.rest_position(seg[1]) - Rig.rest_position(seg[0])).normalized()
				var got: Vector3 = (global[seg[0]] as Basis) * rest_dir
				worst = maxf(worst, rad_to_deg(got.angle_to((to_src - from_src).normalized())))
			var hips: Vector3 = src.get_bone_global_pose(src_bone["Hips"]).origin
			anim.position_track_insert_key(hips_t, time, Rig.rest_position("Hips") + (hips - hips_rest) * hip_scale)
		lib.add_animation(out_name, anim)
		print("[retarget] %s → %s  (%.2f s, %d cuadros, %s) · error máx de dirección de segmentos %.1f°" % [src_name, out_name, source.length,
				frames + 1, "loop" if source.loop_mode != Animation.LOOP_NONE else "un disparo", worst])
		if worst > MAX_ERROR_DEG:
			printerr("[retarget] ERROR: %s se desvía %.1f° del original (máx. %.0f°)" % [src_name, worst, MAX_ERROR_DEG])
			failed = true
	var out := _arg("out")
	var err := ResourceSaver.save(lib, out)
	print("[retarget] ", "guardado " + out if err == OK else "ERROR al guardar: " + error_string(err))
	quit(0 if err == OK and not failed else 1)
