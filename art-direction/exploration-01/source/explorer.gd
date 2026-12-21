extends Node
## Renderiza la exploración de estilos: por cada estilo, los 5 arquetipos en
## alineación (ortográfica), siluetas, retratos, rostros, vista a distancia de
## juego y una prueba de multitud (25 personajes) con GPU y draw calls reales.
## Uso: Godot --path . res://art-direction/exploration-01/source/explorer.tscn

const Archetypes := preload("res://art-direction/exploration-01/source/archetypes.gd")
const Styles := preload("res://art-direction/exploration-01/source/styles.gd")
const Builder := preload("res://art-direction/exploration-01/source/body_builder.gd")

const OUT := "res://art-direction/exploration-01/boards"
const TURN := 24.0 # giro de tres cuartos

var _vp: SubViewport
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_cam = Camera3D.new()
	_vp.add_child(_cam)
	_cam.make_current()
	RenderingServer.viewport_set_measure_render_time(_vp.get_viewport_rid(), true)

	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--style="):
			only = a.substr(8)
	# Las métricas se combinan con las existentes: se puede renderizar un estilo a la vez.
	var metrics := {"styles": []}
	var path := OUT.path_join("metrics.json")
	if FileAccess.file_exists(path):
		var prev = JSON.parse_string(FileAccess.get_file_as_string(path))
		if prev is Dictionary:
			metrics = prev
	metrics["generated_at"] = Time.get_datetime_string_from_system()
	for st in Styles.STYLES:
		if only != "" and st.id != only:
			continue
		print("[explorer] ", st.id)
		var result: Dictionary = await _render_style(st)
		metrics.styles = metrics.styles.filter(func(e): return e.id != st.id)
		metrics.styles.append(result)
	var order := Styles.STYLES.map(func(e): return e.id)
	metrics.styles.sort_custom(func(a, b): return order.find(a.id) < order.find(b.id))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(metrics, "\t", false))
	f.close()
	print("[explorer] listo")
	get_tree().quit()


func _render_style(st: Dictionary) -> Dictionary:
	var dir := ProjectSettings.globalize_path(OUT.path_join(st.id))
	DirAccess.make_dir_recursive_absolute(dir.path_join("portraits"))
	DirAccess.make_dir_recursive_absolute(dir.path_join("faces"))
	var world := Node3D.new()
	_vp.add_child(world)
	world.add_child(Styles.build_stage(st.id))

	# Personajes en fila, con separación según su ancho.
	var chars := []
	var stats := {}
	var x := 0.0
	var max_h := 0.0
	for a in Archetypes.ARCHETYPES:
		var c: Node3D = Builder.build(a, st)
		world.add_child(c)
		var box := _aabb(c)
		c.position.x = x - box.position.x
		x += box.size.x + 0.55 * maxf(box.size.y / 1.75, 0.6)
		max_h = maxf(max_h, box.size.y)
		chars.append(c)
		stats[a.id] = _count(c)
	var shift := -x * 0.5
	for c in chars:
		c.position.x += shift
		c.rotation_degrees.y = TURN
	await get_tree().process_frame

	# 1. Alineación (ortográfica: misma escala en todos los estilos).
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var fit := maxf(max_h * 1.2, x / (1920.0 / 900.0) * 1.06) # que quepan alto y ancho
	_cam.size = fit
	_cam.look_at_from_position(Vector3(0, fit * 0.42 + 3.5, 30), Vector3(0, fit * 0.42, 0))
	await _shot(Vector2i(1920, 900), dir.path_join("lineup.png"))

	# 2. Distancia de juego: cámara en perspectiva a ~11 m.
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov = 60.0
	_cam.look_at_from_position(Vector3(0, 2.2, 11.0 + x * 0.25), Vector3(0, 1.2, 0))
	await _shot(Vector2i(960, 540), dir.path_join("far.png"))

	# 3. Retratos y rostros, uno por uno.
	_cam.fov = 26.0
	for c in chars:
		for o in chars:
			o.visible = o == c
		var box := _aabb(c)
		var center := box.get_center()
		var dist := box.size.y * 0.62 / tan(deg_to_rad(_cam.fov * 0.5))
		_cam.look_at_from_position(center + Vector3(0.05, 0.12, 1.0).normalized() * dist + Vector3(c.position.x * 0, 0, 0), center)
		await _shot(Vector2i(600, 900), dir.path_join("portraits/%s.png" % c.name))
		var head: Vector3 = c.to_global(c.get_meta("head_center"))
		var hr: float = c.get_meta("head_radius")
		var fd := hr * 1.9 / tan(deg_to_rad(_cam.fov * 0.5))
		_cam.look_at_from_position(head + Vector3(0.0, 0.05, 1.0).normalized() * fd, head)
		await _shot(Vector2i(500, 500), dir.path_join("faces/%s.png" % c.name))
	for o in chars:
		o.visible = true

	# 4. Multitud: 25 personajes (5 de cada arquetipo) a distancia de juego.
	var crowd := Node3D.new()
	world.add_child(crowd)
	for i in 4:
		for a in Archetypes.ARCHETYPES:
			var c: Node3D = Builder.build(a, st)
			crowd.add_child(c)
			c.position = Vector3((Archetypes.ARCHETYPES.find(a) - 2) * 2.6, 0, -4.0 - i * 3.2)
			c.rotation_degrees.y = TURN
	_cam.fov = 60.0
	_cam.look_at_from_position(Vector3(0, 3.0, 12.0), Vector3(0, 1.2, -4.0))
	var perf := await _measure(Vector2i(1280, 720))
	crowd.queue_free()

	# 5. Siluetas: todo negro sobre blanco.
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color("16161a")
	for c in chars:
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = black
	for we in world.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = we.environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("f4f2ee")
		env.fog_enabled = false
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	for n in world.get_child(0).get_children():
		if n is MeshInstance3D:
			n.visible = false
	for c in chars:
		c.rotation_degrees.y = 0.0
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = fit
	_cam.look_at_from_position(Vector3(0, fit * 0.42, 30), Vector3(0, fit * 0.42, 0))
	await _shot(Vector2i(1920, 900), dir.path_join("silhouettes.png"))

	world.queue_free()
	await get_tree().process_frame
	return {"id": st.id, "name": st.name, "characters": stats, "crowd_25": perf}


func _shot(size: Vector2i, path: String) -> void:
	_vp.size = size
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_vp.get_texture().get_image().save_png(path)


func _measure(size: Vector2i) -> Dictionary:
	_vp.size = size
	var rid := _vp.get_viewport_rid()
	for i in 30:
		await RenderingServer.frame_post_draw
	var gpu := 0.0
	var cpu := 0.0
	var n := 120
	for i in n:
		await RenderingServer.frame_post_draw
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var draws := RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	return {"gpu_ms": snappedf(gpu / n, 0.01), "cpu_ms": snappedf(cpu / n, 0.01), "draw_calls": draws, "primitives": prims}


func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func _count(root: Node3D) -> Dictionary:
	var tris := 0
	var meshes := 0
	var mats := {}
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var idx = arrays[Mesh.ARRAY_INDEX]
		tris += (idx.size() if idx else arrays[Mesh.ARRAY_VERTEX].size()) / 3
		mats[mi.material_override] = true
	return {"triangles": tris, "parts": meshes, "materials": mats.size()}
