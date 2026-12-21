extends Node
## Exportador de assets: para cada asset de asset-library/ construye su generador,
## exporta model.glb, lo re-importa para validarlo, renderiza previews y escribe
## stats.json (datos generados; nunca se editan a mano).
##
## Uso:  Godot --path . res://tools/godot/asset_exporter.tscn -- --all
##       Godot --path . res://tools/godot/asset_exporter.tscn -- --asset=veg-palm-01,fur-bench-01

const LightingRig := preload("res://scripts/lighting/lighting_rig.gd")
const LightingPresets := preload("res://scripts/lighting/lighting_presets.gd")
const LP := preload("res://scripts/lowpoly.gd")

const LIBRARY := "res://asset-library"
const PREVIEW_SIZE := 512
const THUMB_SIZE := 256
const FOV := 32.0
## Dirección de cámara por vista (el frente de los assets mira a +Z).
const VIEWS := {
	"three-quarter": Vector3(0.75, 0.38, 1.0),
	"front": Vector3(0.0, 0.18, 1.0),
	"side": Vector3(1.0, 0.18, 0.0),
	"back": Vector3(0.0, 0.18, -1.0),
}
const CHARACTER_VIEWS := ["front", "side", "back", "three-quarter"]
const DEFAULT_VIEWS := ["three-quarter", "front"]

var _viewport: SubViewport
var _camera: Camera3D
var _stage: Node3D
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_setup_studio()
	var wanted := _wanted_ids()
	var assets := _find_assets()
	var done := 0
	for dir in assets:
		var manifest: Dictionary = _read_json(dir.path_join("manifest.json"))
		if manifest.is_empty():
			_fail("%s: manifest.json ilegible" % dir)
			continue
		if not wanted.is_empty() and not wanted.has(manifest.get("id", "")):
			continue
		await _export_asset(dir, manifest)
		done += 1
	print("[exporter] %d assets procesados, %d errores" % [done, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _wanted_ids() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset="):
			return Array(a.substr(8).split(",", false))
	return []


func _find_assets() -> Array:
	var out := []
	for category in DirAccess.get_directories_at(LIBRARY):
		var cat_dir := LIBRARY.path_join(category)
		for id in DirAccess.get_directories_at(cat_dir):
			var dir := cat_dir.path_join(id)
			if FileAccess.file_exists(dir.path_join("manifest.json")):
				out.append(dir)
	out.sort()
	return out


func _setup_studio() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(PREVIEW_SIZE, PREVIEW_SIZE)
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	var rig := LightingRig.new()
	_viewport.add_child(rig)
	rig.apply(LightingPresets.cinematic())
	rig.environment.fog_enabled = false # la niebla lava los assets grandes en primer plano
	var floor_plane := PlaneMesh.new()
	floor_plane.size = Vector2(600, 600)
	var studio := Node3D.new()
	_viewport.add_child(studio)
	LP.mesh(studio, floor_plane, Vector3(0, -0.002, 0), LP.mat(Color("cdb98c"), 0.06, 2.0))

	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.far = 2000.0
	_viewport.add_child(_camera)
	_camera.make_current()


func _export_asset(dir: String, manifest: Dictionary) -> void:
	var id: String = manifest.get("id", "")
	var source: Dictionary = manifest.get("source", {})
	var export_cfg: Dictionary = manifest.get("export", {})
	var params: Dictionary = export_cfg.get("params", {})
	var gen_path := dir.path_join(source.get("entry", "source/generator.gd"))
	if source.get("type", "") != "procedural-gdscript" or not ResourceLoader.exists(gen_path):
		_fail("%s: generador no encontrado (%s)" % [id, gen_path])
		return
	var gen: GDScript = load(gen_path)
	if gen == null or not gen.can_instantiate() or not _has_static(gen, "build"):
		_fail("%s: el generador no compila o no define build() (%s)" % [id, gen_path])
		return
	print("[exporter] %s" % id)

	# 1. Construir y medir.
	if _stage:
		_stage.queue_free()
	_stage = gen.build(params)
	_viewport.add_child(_stage)
	await get_tree().process_frame
	var stats := _measure(_stage)
	stats["id"] = id
	stats["version"] = manifest.get("version", "")
	stats["exported_at"] = Time.get_datetime_string_from_system(true) + "Z"
	stats["exporter"] = "Godot %s" % Engine.get_version_info().string

	# 2. Recursos extra del generador (p. ej. AnimationLibrary).
	if _has_static(gen, "export_resources"):
		stats["resources"] = gen.export_resources(dir)

	# 3. GLB + validación re-importándolo en Godot.
	var model_rel: String = export_cfg.get("model", "")
	if not model_rel.is_empty():
		var glb_path := ProjectSettings.globalize_path(dir.path_join(model_rel))
		var err := _export_glb(gen.build(params), glb_path)
		stats["godot_import"] = _validate_glb(glb_path, stats) if err == OK \
				else {"ok": false, "error": "export falló (%s)" % error_string(err)}
		if not stats["godot_import"].get("ok", false):
			_fail("%s: GLB no válido: %s" % [id, stats["godot_import"]])

	# 4. Previews.
	var category: String = manifest.get("category", "")
	var views: Array = CHARACTER_VIEWS if category in ["characters", "animations"] else DEFAULT_VIEWS
	var abs_dir := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(abs_dir.path_join("renders"))
	DirAccess.make_dir_recursive_absolute(abs_dir.path_join("thumbnails"))
	var aabb: AABB = _world_aabb(_stage)
	var renders := []
	for view in views:
		var img := await _render(aabb, VIEWS[view])
		img.save_png(abs_dir.path_join("renders/%s.png" % view))
		renders.append("renders/%s.png" % view)
	# Familias (VARIANT_COUNT > 1): un render por variante, con su nombre, y una
	# hoja con todas que pasa a ser el preview (las variantes quedan a la vista).
	var n_var: int = int(gen.get_script_constant_map().get("VARIANT_COUNT", 1))
	var family: Image = null
	if n_var > 1:
		for f in DirAccess.get_files_at(abs_dir.path_join("renders")):
			if f.begins_with("v") and f.length() > 4 and f.substr(1, 2).is_valid_int() and f.ends_with(".png"):
				DirAccess.remove_absolute(abs_dir.path_join("renders").path_join(f))
		var names: Array = manifest.get("variants", [])
		var shots := []
		_stage.visible = false
		for i in n_var:
			var node: Node3D = gen.build(params.merged({"variant": i}, true))
			_viewport.add_child(node)
			await get_tree().process_frame
			var img := await _render(_world_aabb(node), VIEWS["three-quarter"])
			var nm: String = String(names[i].get("name", node.name)) if i < names.size() else String(node.name)
			var rel := "renders/v%02d-%s.png" % [i, nm.to_snake_case().replace("_", "-")]
			img.save_png(abs_dir.path_join(rel))
			renders.append(rel)
			shots.append(img)
			node.queue_free()
		_stage.visible = true
		family = _grid_sheet(shots)
		family.save_png(abs_dir.path_join("renders/variants.png"))
		renders.append("renders/variants.png")
	if family != null:
		family.save_png(abs_dir.path_join("preview.png"))
	elif _has_static(gen, "preview_poses"):
		var sheet := await _pose_sheet(_stage, gen.preview_poses(), aabb)
		sheet.save_png(abs_dir.path_join("renders/poses.png"))
		renders.append("renders/poses.png")
		sheet.save_png(abs_dir.path_join("preview.png"))
	else:
		var main := await _render(aabb, VIEWS["three-quarter"])
		main.save_png(abs_dir.path_join("preview.png"))
	var thumb := Image.load_from_file(abs_dir.path_join("preview.png"))
	thumb.resize(THUMB_SIZE, THUMB_SIZE, Image.INTERPOLATE_LANCZOS)
	thumb.save_png(abs_dir.path_join("thumbnails/thumb-%d.png" % THUMB_SIZE))
	stats["renders"] = renders

	_write_json(dir.path_join("stats.json"), stats)


func _has_static(script: GDScript, method: String) -> bool:
	for m in script.get_script_method_list():
		if m.name == method:
			return true
	return false


# --- Medición ---------------------------------------------------------------

func _measure(root: Node3D) -> Dictionary:
	var tris := 0
	var surfaces := 0
	var instances := 0
	var colors := {}
	for mi in _mesh_instances(root):
		instances += 1
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			surfaces += 1
			var arrays := mesh.surface_get_arrays(s)
			var idx = arrays[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx else arrays[Mesh.ARRAY_VERTEX].size()) / 3
			var m: Material = mi.get_active_material(s)
			if m is ShaderMaterial and m.get_shader_parameter("albedo") is Color:
				colors["#" + m.get_shader_parameter("albedo").to_html(false)] = true
			elif m is BaseMaterial3D:
				# Materiales estándar (color de vértice pintado o textura): color base.
				colors["#" + (m as BaseMaterial3D).albedo_color.to_html(false)] = true
	var aabb := _world_aabb(root)
	var out := {
		"triangles": tris,
		"surfaces": surfaces,
		"mesh_instances": instances,
		"dimensions": _round3(aabb.size),
		"aabb_min": _round3(aabb.position),
		"aabb_max": _round3(aabb.end),
		"colors": colors.keys(),
		"material": "mat-lowpoly-faceted-01" if not colors.is_empty() else "",
		"collision_bodies": root.find_children("*", "CollisionObject3D", true, false).size(),
	}
	var skeletons := root.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var sk: Skeleton3D = skeletons[0]
		var bones := []
		for b in sk.get_bone_count():
			bones.append(sk.get_bone_name(b))
		out["bones"] = bones
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		out["animations"] = Array(players[0].get_animation_list())
	return out


func _mesh_instances(root: Node) -> Array:
	var out := []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if n.mesh:
			out.append(n)
	return out


func _world_aabb(root: Node3D) -> AABB:
	var aabb := AABB()
	var first := true
	for mi in _mesh_instances(root):
		var box: AABB = mi.global_transform * mi.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	return aabb


func _round3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


# --- GLB --------------------------------------------------------------------

func _export_glb(root: Node3D, path: String) -> Error:
	# El GLB lleva solo geometría: sin colisiones y con materiales estándar
	# (el shader facetado no existe en glTF; se conserva el color base).
	# Los párpados cerrados (malla oculta del pestañeo) no van al GLB.
	for lids in root.find_children("Lids", "MeshInstance3D", true, false):
		lids.get_parent().remove_child(lids)
		lids.free()
	for body in root.find_children("*", "CollisionObject3D", true, false):
		body.get_parent().remove_child(body)
		body.free()
	var cache := {}
	for mi in _mesh_instances(root):
		var mesh: Mesh = mi.mesh.duplicate()
		for s in mesh.get_surface_count():
			var std := _standard(mi.get_active_material(s), cache)
			if mesh is PrimitiveMesh:
				mesh.material = std
			else:
				mesh.surface_set_material(s, std)
		mi.mesh = mesh
		mi.material_override = null
	_set_owner(root, root)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(root, state)
	if err == OK:
		err = doc.write_to_filesystem(state, path)
	root.free()
	return err


func _standard(m: Material, cache: Dictionary) -> Material:
	var c := Color.WHITE
	if m is ShaderMaterial and m.get_shader_parameter("albedo") is Color:
		c = m.get_shader_parameter("albedo")
	var key := c.to_html(false)
	if not cache.has(key):
		var std := StandardMaterial3D.new()
		std.resource_name = "lowpoly_" + key
		std.albedo_color = c
		std.roughness = 1.0
		cache[key] = std
	return cache[key]


func _set_owner(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_set_owner(child, owner_node)


func _validate_glb(path: String, stats: Dictionary) -> Dictionary:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(path, state)
	if err != OK:
		return {"ok": false, "error": "no se pudo leer (%s)" % error_string(err)}
	var scene := doc.generate_scene(state)
	if scene == null:
		return {"ok": false, "error": "generate_scene devolvió null"}
	add_child(scene)
	var meshes := scene.find_children("*", "ImporterMeshInstance3D", true, false).size() \
			+ _mesh_instances(scene).size()
	var size := _world_aabb(scene).size
	scene.queue_free()
	var expected := LP.v3(stats["dimensions"])
	var size_ok := (size - expected).length() <= 0.05 * maxf(expected.length(), 0.1)
	return {
		"ok": meshes > 0 and state.get_materials().size() > 0 and size_ok,
		"size_matches_source": size_ok,
		"meshes": meshes,
		"materials": state.get_materials().size(),
		"dimensions": _round3(size),
		"bytes": FileAccess.get_file_as_bytes(path).size(),
	}


# --- Render -----------------------------------------------------------------

func _render(aabb: AABB, dir: Vector3) -> Image:
	var center := aabb.get_center()
	var radius := maxf(aabb.size.length() * 0.5, 0.3)
	var dist := radius / sin(deg_to_rad(FOV * 0.5)) * 1.02
	_camera.near = maxf(dist * 0.01, 0.02)
	_camera.look_at_from_position(center + dir.normalized() * dist, center)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return _viewport.get_texture().get_image()


## Hoja de poses: una celda por [animación, tiempo] (vista tres cuartos).
func _pose_sheet(root: Node3D, poses: Array, aabb: AABB) -> Image:
	var player: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	var cols := 3
	var rows := ceili(poses.size() / float(cols))
	var cell := PREVIEW_SIZE / cols
	var sheet := Image.create(PREVIEW_SIZE, PREVIEW_SIZE, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("15181d"))
	var y_off := (PREVIEW_SIZE - rows * cell) / 2
	# Encuadre con margen para poses extendidas.
	var framed := aabb.grow(0.25)
	for i in poses.size():
		player.play(poses[i][0])
		player.seek(poses[i][1], true)
		player.pause()
		var img := await _render(framed, VIEWS["three-quarter"])
		img.convert(Image.FORMAT_RGBA8)
		img.resize(cell, cell, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % cols) * cell, y_off + (i / cols) * cell))
	return sheet


## Hoja en grilla de imágenes (una celda por variante de una familia).
func _grid_sheet(imgs: Array) -> Image:
	var cols := ceili(sqrt(imgs.size()))
	var rows := ceili(imgs.size() / float(cols))
	var cell := PREVIEW_SIZE / cols
	var sheet := Image.create(PREVIEW_SIZE, PREVIEW_SIZE, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("15181d"))
	var y_off := (PREVIEW_SIZE - rows * cell) / 2
	for i in imgs.size():
		var img: Image = (imgs[i] as Image).duplicate()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(cell, cell, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % cols) * cell, y_off + (i / cols) * cell))
	return sheet


# --- Archivos ---------------------------------------------------------------

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _write_json(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t", false) + "\n")
	f.close()


func _fail(msg: String) -> void:
	_failures += 1
	push_error("[exporter] " + msg)
	printerr("[exporter] ERROR " + msg)
