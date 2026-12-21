extends SceneTree
## Estudio de inspección: renderiza uno o varios assets (personajes, vehículos,
## props) con una iluminación fija y encuadre automático. Lo usan las pruebas
## visuales (tools/qa), la biblia visual y cualquier agente que necesite MIRAR
## lo que construyó antes de darlo por terminado.
##
## Uso:
##   $GODOT --path . --script tools/godot/studio.gd -- --asset=chr-frog-office-01 --variants=0-9 --out=/ruta/x.png
## Qué mostrar (uno de):
##   --asset=id[,id…]     assets de la biblioteca (busca su generador)
##   --gen=res://…gd      un generador cualquiera
##   --glb=/ruta.glb      un modelo externo (imprime reporte técnico)
## Opciones:
##   --variants=0-4|0,3,7  una instancia por variante ({"variant": n})
##   --params='{…}'        parámetros extra para build()
##   --view=auto|head|torso  encuadre (auto = todo; head/torso para personajes)
##   --yaw=20              giro de los modelos (grados)
##   --cam=front|side|back|34|34r|34b|top  dirección de cámara (34r = frente y lado derecho; 34b = atrás) (default 34 para vehículos, front para personajes)
##   --anim=walk --t=0.3   posa personajes con un clip de anim-humanoid-locomotion-01
##   --glb_anim=Idle       posa un GLB con su propio AnimationPlayer
##   --hide=Cape,Hat       oculta piezas de un GLB por nombre
##   --light=studio|game   iluminación de estudio (fondo oscuro) o la del juego
##   --bg=dark|light       fondo carbón (personajes) o gris claro (vehículos oscuros)
##   --size=1600x900 --spacing=1.2 --height=1.94 (alto al que se escala un GLB)

const LoftMesh := preload("res://scripts/mesh/loft_mesh.gd")
const AnimationSet := preload("res://scripts/character/animation_set.gd")
const LightingRig := preload("res://scripts/lighting/lighting_rig.gd")
const LightingPresets := preload("res://scripts/lighting/lighting_presets.gd")

var _args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_args[kv[0]] = kv[1]
	_run.call_deferred()


func _arg(key: String, default := "") -> String:
	return String(_args.get(key, default))


func _run() -> void:
	var items := _build_items()
	if items.is_empty():
		printerr("[studio] nada que mostrar")
		quit(1)
		return
	var size := Vector2i(900, 1350)
	if _args.has("size"):
		var wh := _arg("size").split("x")
		size = Vector2i(int(wh[0]), int(wh[1]))
	elif items.size() > 1:
		size = Vector2i(clampi(items.size() * 380, 900, 3600), 1000)
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	_lights(vp)

	# Fila de modelos centrada en el origen.
	var spacing := float(_arg("spacing", "0"))
	var widths := []
	for it in items:
		vp.add_child(it)
		it.rotation_degrees.y = float(_arg("yaw", "20"))
		widths.append(_aabb(it).size)
	var total := 0.0
	for w in widths:
		total += maxf(w.x, w.z) * 0.75 + (spacing if spacing > 0.0 else 0.35)
	var x := -total * 0.5
	var box := AABB()
	for i in items.size():
		var step: float = maxf(widths[i].x, widths[i].z) * 0.75 + (spacing if spacing > 0.0 else 0.35)
		items[i].position.x = x + step * 0.5
		x += step
		_pose(items[i])
		var b := _aabb(items[i])
		box = b if i == 0 else box.merge(b)
	_base(vp, box)

	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.make_current()
	var view := _arg("view", "auto")
	var is_vehicle := box.size.y < maxf(box.size.x, box.size.z) * 0.9 and items.size() == 1
	var dirs := {"front": Vector3(0, 0.12, 1), "side": Vector3(1, 0.12, 0), "back": Vector3(0, 0.12, -1), "34": Vector3(0.75, 0.42, 1.0),
			"34r": Vector3(-0.8, 0.36, 1.0), "34b": Vector3(-0.75, 0.42, -1.0), "top": Vector3(0.01, 1, 0.3)}
	var dir: Vector3 = dirs.get(_arg("cam", "34" if is_vehicle else "front"), dirs.front)
	var focus := box
	if view == "head":
		focus = AABB(Vector3(box.position.x, box.end.y - box.size.y * 0.36, box.position.z), Vector3(box.size.x, box.size.y * 0.36, box.size.z))
	elif view == "torso":
		focus = AABB(Vector3(box.position.x, box.end.y - box.size.y * 0.62, box.position.z), Vector3(box.size.x, box.size.y * 0.62, box.size.z))
	var center := focus.get_center()
	var aspect := float(size.x) / size.y
	var half_h := focus.size.y * 0.5
	var half_w := Vector2(focus.size.x, focus.size.z).length() * 0.5 if items.size() == 1 else focus.size.x * 0.5
	var need := maxf(half_h, half_w / aspect) * 1.16
	var dist := need / tan(deg_to_rad(15.0)) + focus.size.z * 0.5
	cam.look_at_from_position(center + dir.normalized() * dist, center)
	for k in 5:
		await RenderingServer.frame_post_draw
	var out := _arg("out", "user://studio.png")
	vp.get_texture().get_image().save_png(out)
	print("[studio] ", out)
	quit()


func _build_items() -> Array:
	var items := []
	var params: Dictionary = JSON.parse_string(_arg("params", "{}"))
	var variants := []
	if _args.has("variants"):
		for chunk in _arg("variants").split(","):
			if chunk.contains("-"):
				var ab := chunk.split("-")
				for v in range(int(ab[0]), int(ab[1]) + 1):
					variants.append(v)
			else:
				variants.append(int(chunk))
	var gens := []
	if _args.has("glb"):
		var g := _load_glb(_arg("glb"))
		return [g] if g else []
	if _args.has("gen"):
		gens.append(_arg("gen"))
	for id in _arg("asset").split(",", false):
		var path := _find_generator(id)
		if path == "":
			printerr("[studio] no existe el asset ", id)
		else:
			gens.append(path)
	for path in gens:
		var gen: GDScript = load(path)
		if gen == null:
			continue
		if variants.is_empty():
			items.append(gen.build(params))
		else:
			for v in variants:
				items.append(gen.build(params.merged({"variant": v}, true)))
	return items


func _find_generator(id: String) -> String:
	var lib := DirAccess.open("res://asset-library")
	for cat in lib.get_directories():
		var p := "res://asset-library/%s/%s/source/generator.gd" % [cat, id]
		if FileAccess.file_exists(p):
			return p
	return ""


func _pose(item: Node3D) -> void:
	if _args.has("glb_anim"):
		var players := item.find_children("*", "AnimationPlayer", true, false)
		if players.size() > 0:
			var gap: AnimationPlayer = players[0]
			gap.play(_arg("glb_anim"))
			gap.seek(float(_arg("t", "0")), true)
			gap.pause()
	if _args.has("anim"):
		var skel: Skeleton3D = item.find_child("Skeleton3D", true, false)
		if skel:
			var ap := AnimationPlayer.new()
			skel.get_parent().add_child(ap)
			ap.root_node = NodePath("..")
			var lib: AnimationLibrary = AnimationSet.library()
			ap.add_animation_library("", lib)
			ap.play(_arg("anim"))
			ap.seek(float(_arg("t", "0")), true)
			ap.pause()
			skel.force_update_all_bone_transforms()


## AABB en mundo de las mallas visibles (las mallas con skin usan su caja en reposo).
func _aabb(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for n in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _lights(vp: SubViewport) -> void:
	if _arg("light", "studio") == "game":
		var rig := LightingRig.new()
		vp.add_child(rig)
		rig.apply(LightingPresets.cinematic())
		rig.environment.fog_enabled = false
		return
	# Estudio: fondo carbón; relleno hemisférico generoso (nada queda en negro);
	# luz principal cálida desde arriba a la izquierda; contorno frío desde atrás.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("aab4c6")
	sky_mat.sky_horizon_color = Color("8d939e")
	sky_mat.ground_horizon_color = Color("77716b")
	sky_mat.ground_bottom_color = Color("5a544e")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("c4c8ce") if _arg("bg", "dark") == "light" else Color("1c1e22")
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffe9d0")
	key.light_energy = 1.25
	key.shadow_enabled = true
	key.shadow_blur = 2.5
	key.shadow_bias = 0.08
	key.shadow_normal_bias = 2.0
	key.directional_shadow_max_distance = 40.0
	key.rotation_degrees = Vector3(-46, -32, 0)
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("a9c4ff")
	rim.light_energy = 0.8
	rim.rotation_degrees = Vector3(-18, 150, 0)
	vp.add_child(rim)


## Base de piedra poligonal bajo los modelos.
func _base(vp: SubViewport, box: AABB) -> void:
	var w := maxf(box.size.x * 0.5 + 0.45, 0.6)
	var d := maxf(box.size.z * 0.5 + 0.45, 0.55)
	var h := 0.06
	var stone := LoftMesh.new()
	stone.segments = 10
	stone.jag = 0.05
	stone.seed = 7
	stone.tones = [Color("2e2e31"), Color("4a4a4e"), Color("5e5e62")]
	if _arg("bg", "dark") == "light":
		stone.tones = [Color("8e9198"), Color("aeb1b8"), Color("c0c3c9")]
	stone.paint = 0.12
	stone.top_light = 0.3
	var c := Vector3(box.get_center().x, -h, box.get_center().z)
	stone.rings = [{"p": c, "w": w + 0.05, "u": d + 0.05, "d": d + 0.05, "e": 3.0}, {"p": c + Vector3(0, h * 0.7, 0), "w": w + 0.03, "u": d + 0.03, "d": d + 0.03, "e": 3.0},
			{"p": c + Vector3(0, h, 0), "w": w, "u": d, "d": d, "e": 3.0}]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	var base := MeshInstance3D.new()
	base.mesh = stone
	base.material_override = mat
	vp.add_child(base)


## Carga un GLB externo, lo normaliza (alto, pies en y = 0, centrado) e imprime
## el reporte de triángulos, materiales, texturas y esqueleto.
func _load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		printerr("[studio] no se pudo leer ", path)
		return null
	var scene: Node3D = doc.generate_scene(state)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		for h in _arg("hide").split(",", false):
			if String(node.name).contains(h):
				node.get_parent().remove_child(node)
				node.free()
				break
	root.add_child(scene)
	var tris := 0
	var mats := {}
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var idx = arr[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx != null else arr[Mesh.ARRAY_VERTEX].size()) / 3
			var m: Material = mi.get_active_material(si)
			if m:
				mats[m] = true
	var aabb := _aabb(scene)
	print("[studio] triángulos: ", tris)
	print("[studio] materiales: ", mats.size())
	for m in mats:
		if m is BaseMaterial3D:
			for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ORM]:
				var t: Texture2D = m.get_texture(slot)
				if t:
					print("[studio]   %s textura %d: %dx%d" % [m.resource_name, slot, t.get_width(), t.get_height()])
	var skels := scene.find_children("*", "Skeleton3D", true, false)
	print("[studio] esqueleto: ", "sí (%d huesos)" % skels[0].get_bone_count() if skels.size() > 0 else "no")
	print("[studio] animaciones: ", scene.find_children("*", "AnimationPlayer", true, false).size())
	print("[studio] tamaño original (m): ", aabb.size)
	var k := float(_arg("height", "1.94")) / maxf(aabb.size.y, 0.001)
	root.remove_child(scene)
	var holder := Node3D.new()
	holder.add_child(scene)
	scene.scale = Vector3.ONE * k
	scene.position = Vector3(-aabb.get_center().x, -aabb.position.y, -aabb.get_center().z) * k
	return holder
