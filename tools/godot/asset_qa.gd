extends SceneTree
## Control de calidad de assets: construye cada asset con su generador, lo mide
## y escribe un informe `qa.json` junto a su manifiesto. Un asset no está
## terminado si su informe tiene errores (docs/ASSET_QUALITY_STANDARDS.md).
##
## Uso (necesita ventana, igual que el exportador):
##   $GODOT --path . --script tools/godot/asset_qa.gd -- --all
##   $GODOT --path . --script tools/godot/asset_qa.gd -- --asset=chr-bernardo-01,veh-bus-red-01
## Sale con código 1 si algún asset revisado tiene errores.
##
## Qué revisa:
##   geometría   vértices finitos, triángulos degenerados, normales unitarias y
##               coherentes con la cara, escala, pivote en la base, centrado
##   rendimiento triángulos, superficies (draw calls), nodos de malla, texturas
##   personajes  esqueleto y huesos de rig-humanoid-01, pesos de piel, huesos sin
##               vértices, todos los clips reproducibles, pies bajo el suelo,
##               altura de pie y sentado (cabe en un vehículo)
##   vehículos   ruedas y ejes del contrato, luces emisivas compartidas, frente a
##               +Z, conductor a la izquierda, sin colisiones propias, cajas de
##               colisión acordes al modelo, asiento con espacio, patentes

const Rig := preload("res://asset-library/characters/rig-humanoid-01/source/generator.gd")
const Locomotion := preload("res://asset-library/animations/anim-humanoid-locomotion-01/source/generator.gd")
const LP := preload("res://scripts/lowpoly.gd")
const AnimationSet := preload("res://scripts/character/animation_set.gd")
const VK := preload("res://scripts/kit/vehicle_kit.gd")
const Catalog := preload("res://scripts/kit/vehicle_catalog.gd")

const LIBRARY := "res://asset-library"
## Presupuestos por categoría: [triángulos, superficies de malla].
const BUDGET := {"characters": [6500, 3], "vehicles": [7000, 40], "buildings": [8000, 12], "architecture-details": [1500, 8],
	"vegetation": [400, 4], "street-furniture": [300, 4], "props": [600, 6]}
const BUS_TRIS := 10000
## Rango de la mayor dimensión (m) por categoría.
const SCALE := {"characters": [1.1, 2.3], "vehicles": [1.0, 20.0], "buildings": [2.0, 140.0], "architecture-details": [0.2, 40.0],
	"vegetation": [0.05, 30.0], "street-furniture": [0.2, 8.0], "props": [0.05, 5.0]}
## Contrato de altura sentado (m): un personaje sentado (clip drive_sit) mide a lo
## más SEATED_MAX desde sus pies, y todo vehículo deja al menos eso entre los
## pies del conductor (DRIVER_FEET_BELOW_SEAT bajo el cojín) y el techo.
const SEATED_MAX := 1.45
const DRIVER_FEET_BELOW_SEAT := 0.14

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var wanted := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset="):
			wanted = Array(a.substr(8).split(",", false))
	var lib := DirAccess.open(LIBRARY)
	var count := 0
	for cat in lib.get_directories():
		var cdir := DirAccess.open(LIBRARY.path_join(cat))
		for id in cdir.get_directories():
			if not wanted.is_empty() and not id in wanted:
				continue
			var dir := LIBRARY.path_join(cat).path_join(id)
			var mpath := dir.path_join("manifest.json")
			if not FileAccess.file_exists(mpath):
				continue
			var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mpath))
			if manifest.get("status", "") == "deprecated" and wanted.is_empty():
				continue
			if cat in ["materials", "animations"] or id.begins_with("rig-"):
				continue
			await _check_asset(dir, manifest)
			count += 1
	print("[qa] %d assets revisados, %d con errores" % [count, _failed])
	quit(1 if _failed > 0 else 0)


func _check_asset(dir: String, manifest: Dictionary) -> void:
	var id: String = manifest.id
	var cat: String = manifest.category
	var errors := []
	var warnings := []
	var metrics := {}
	var gen: GDScript = load(dir.path_join(manifest.source.get("entry", "source/generator.gd")))
	if gen == null or not gen.can_instantiate():
		errors.append("el generador no compila")
	else:
		var variants := [-1]
		var consts := gen.get_script_constant_map()
		if consts.has("VARIANT_COUNT"):
			variants = range(int(consts.VARIANT_COUNT))
		var per_variant := []
		for v in variants:
			var params: Dictionary = manifest.export.get("params", {}).duplicate()
			if v >= 0:
				params["variant"] = v
			var node: Node3D = gen.build(params)
			if not cat in ["characters", "vehicles"]:
				node = LP.bake(node) # el juego fusiona por material al instanciar (main.gd::_place)
			root.add_child(node)
			await process_frame
			var tag := "" if v < 0 else "variante %d: " % v
			var m := {}
			_geometry(node, cat, m, errors, warnings, tag)
			if cat == "characters":
				_character(node, manifest, m, errors, warnings, tag)
			elif cat == "vehicles":
				_vehicle(node, gen, params, m, errors, warnings, tag)
			per_variant.append(m)
			node.queue_free()
			await process_frame
		metrics = per_variant[0] if per_variant.size() == 1 else {"variants": per_variant}
	var report := {"id": id, "version": manifest.get("version", ""), "checked_at": Time.get_datetime_string_from_system(true) + "Z",
			"result": "fail" if errors.size() > 0 else "pass", "errors": errors, "warnings": warnings, "metrics": metrics}
	var f := FileAccess.open(dir.path_join("qa.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "\t") + "\n")
	f.close()
	if errors.size() > 0:
		_failed += 1
	print("[qa] %s %s  (%d errores, %d avisos)" % ["FAIL" if errors.size() > 0 else "ok  ", id, errors.size(), warnings.size()])
	for e in errors:
		print("       ERROR ", e)
	for w in warnings:
		print("       aviso ", w)


func _meshes(node: Node) -> Array:
	return node.find_children("*", "MeshInstance3D", true, false)


# --- Geometría y rendimiento ---------------------------------------------------

func _geometry(node: Node3D, cat: String, m: Dictionary, errors: Array, warnings: Array, tag: String) -> void:
	var tris := 0
	var surfaces := 0
	var degenerate := 0
	var flipped := 0
	var bad_normals := 0
	var box := AABB()
	var first := true
	var max_tex := 0
	var materials := {}
	for n in _meshes(node):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			errors.append(tag + "MeshInstance3D sin malla: " + String(mi.name))
			continue
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			surfaces += 1
			var mat: Material = mi.get_active_material(s)
			if mat:
				materials[mat] = true
				if mat is BaseMaterial3D and mat.albedo_texture:
					max_tex = maxi(max_tex, maxi(mat.albedo_texture.get_width(), mat.albedo_texture.get_height()))
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm = arr[Mesh.ARRAY_NORMAL]
			var idx = arr[Mesh.ARRAY_INDEX]
			for p in v:
				if not p.is_finite():
					errors.append(tag + "vértice no finito en " + String(mi.name))
					break
				var w := xf * p
				box = AABB(w, Vector3.ZERO) if first else box.expand(w)
				first = false
			if nrm == null:
				errors.append(tag + "malla sin normales: " + String(mi.name))
				continue
			for q in nrm:
				if absf(q.length() - 1.0) > 0.02:
					bad_normals += 1
			var count: int = idx.size() if idx != null else v.size()
			tris += count / 3
			for t in range(0, count, 3):
				var a: Vector3 = v[idx[t] if idx != null else t]
				var b: Vector3 = v[idx[t + 1] if idx != null else t + 1]
				var c: Vector3 = v[idx[t + 2] if idx != null else t + 2]
				var g := (c - a).cross(b - a) # frente de Godot: sentido horario
				if g.length() < 1e-9:
					degenerate += 1
					continue
				var na: Vector3 = nrm[idx[t] if idx != null else t]
				if g.normalized().dot(na) < -0.2:
					flipped += 1
	m["triangles"] = tris
	m["surfaces"] = surfaces
	m["materials"] = materials.size()
	m["mesh_nodes"] = _meshes(node).size()
	m["labels"] = node.find_children("*", "Label3D", true, false).size()
	m["max_texture"] = max_tex
	m["dimensions"] = [snappedf(box.size.x, 0.01), snappedf(box.size.y, 0.01), snappedf(box.size.z, 0.01)]
	m["degenerate_triangles"] = degenerate
	m["flipped_triangles"] = flipped
	if tris == 0:
		errors.append(tag + "sin geometría")
		return
	# Las primitivas de Godot (polos de esferas, conos) traen triángulos degenerados:
	# en los assets del mundo es un aviso; en los kits (lofts) es un error.
	var strict := cat in ["characters", "vehicles"]
	if float(degenerate) / tris > 0.03 and strict:
		errors.append(tag + "%d triángulos degenerados (%.1f %%)" % [degenerate, 100.0 * degenerate / tris])
	elif degenerate > 0:
		warnings.append(tag + "%d triángulos degenerados" % degenerate)
	if float(flipped) / tris > 0.01:
		errors.append(tag + "%d triángulos con la normal invertida respecto de la cara (%.1f %%)" % [flipped, 100.0 * flipped / tris])
	if bad_normals > 0:
		errors.append(tag + "%d normales no unitarias" % bad_normals)
	var budget: Array = BUDGET.get(cat, [20000, 40])
	var tri_budget: int = budget[0]
	if cat == "vehicles" and box.size.z > 9.0:
		tri_budget = BUS_TRIS
	if tris > tri_budget:
		errors.append(tag + "%d triángulos: supera el presupuesto de %d" % [tris, tri_budget])
	if surfaces > int(budget[1]):
		errors.append(tag + "%d superficies (draw calls): supera el presupuesto de %d" % [surfaces, budget[1]])
	if max_tex > 1024:
		errors.append(tag + "textura de %d px: el máximo es 1024" % max_tex)
	var range_m: Array = SCALE.get(cat, [0.01, 500.0])
	var biggest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if biggest < float(range_m[0]) or biggest > float(range_m[1]):
		errors.append(tag + "escala fuera de rango: %.2f m (esperado %s–%s m)" % [biggest, range_m[0], range_m[1]])
	if absf(box.position.y) > 0.05:
		(errors if cat in ["characters", "vehicles"] else warnings).append(tag + "la base no está en y = 0 (mínimo en %.3f m)" % box.position.y)
	var off := Vector2(box.get_center().x, box.get_center().z)
	if cat == "vehicles" and absf(off.x) > 0.06:
		errors.append(tag + "no está centrado en X (centro en %.3f m)" % off.x)
	elif cat != "vehicles" and off.length() > maxf(box.size.x, box.size.z) * 0.3:
		warnings.append(tag + "pivote desplazado del centro (%.2f, %.2f)" % [off.x, off.y])


# --- Personajes ------------------------------------------------------------------

func _character(node: Node3D, manifest: Dictionary, m: Dictionary, errors: Array, warnings: Array, tag: String) -> void:
	var skels := node.find_children("*", "Skeleton3D", true, false)
	if skels.size() != 1:
		errors.append(tag + "debe tener exactamente un Skeleton3D (tiene %d)" % skels.size())
		return
	var skel: Skeleton3D = skels[0]
	if skel.name != Rig.SKELETON_NAME:
		errors.append(tag + "el esqueleto debe llamarse %s" % Rig.SKELETON_NAME)
	if skel.get_parent().name != "Scale":
		errors.append(tag + "el esqueleto debe colgar de un nodo \"Scale\" (escala exportable a glTF)")
	var names := []
	for b in Rig.BONES:
		names.append(b[0])
		var i := skel.find_bone(b[0])
		if i < 0:
			errors.append(tag + "falta el hueso " + String(b[0]))
		elif b[1] != "" and skel.get_bone_name(skel.get_bone_parent(i)) != b[1]:
			errors.append(tag + "el hueso %s debe ser hijo de %s" % [b[0], b[1]])
	for i in skel.get_bone_count():
		# Los huesos dinámicos (pelo, cola) se permiten: no llevan animación.
		if not skel.get_bone_name(i) in names and not skel.get_bone_name(i).begins_with("Dyn_"):
			errors.append(tag + "hueso fuera del rig: " + skel.get_bone_name(i))
	if errors.size() > 0 and tag == "":
		return
	# Pesos de piel.
	var used := {}
	var sample := [] # [posición local, huesos, pesos] cada 3 vértices
	var body: MeshInstance3D = null
	for n in _meshes(node):
		var mi: MeshInstance3D = n
		if mi.skin == null:
			continue
		body = mi
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones = arr[Mesh.ARRAY_BONES]
			var weights = arr[Mesh.ARRAY_WEIGHTS]
			if bones == null or weights == null or bones.size() != v.size() * 4:
				errors.append(tag + "malla con skin sin pesos válidos (4 por vértice)")
				continue
			var bad := 0
			for i in v.size():
				var sum := 0.0
				for k in 4:
					var w: float = weights[i * 4 + k]
					sum += w
					if w > 0.001:
						used[bones[i * 4 + k]] = true
						if bones[i * 4 + k] < 0 or bones[i * 4 + k] >= skel.get_bone_count():
							bad += 1
				if absf(sum - 1.0) > 0.01:
					bad += 1
				# El pelo dinámico es blando: no cuenta para la altura ni para el suelo.
				if i % 3 == 0 and not skel.get_bone_name(bones[i * 4]).begins_with("Dyn_"):
					sample.append([v[i], [bones[i * 4], bones[i * 4 + 1]], [weights[i * 4], weights[i * 4 + 1]]])
			if bad > 0:
				errors.append(tag + "%d vértices con pesos inválidos (no suman 1 o hueso inexistente)" % bad)
	if body == null:
		errors.append(tag + "no hay malla con skin")
		return
	var idle := []
	for b in Rig.BONES:
		if b[0] != "Root" and not used.has(skel.find_bone(b[0])):
			idle.append(b[0])
	if idle.size() > 0:
		errors.append(tag + "huesos sin vértices: " + ", ".join(idle))
	# Animaciones: todos los clips se reproducen; se mide el cuerpo deformado.
	var ap := AnimationPlayer.new()
	skel.get_parent().add_child(ap)
	ap.root_node = NodePath("..")
	var lib: AnimationLibrary = AnimationSet.library() # procedurales + retargeteados
	ap.add_animation_library("", lib)
	var scale: float = (skel.get_parent() as Node3D).scale.y
	var binds := []
	for i in skel.get_bone_count():
		binds.append(skel.get_bone_global_rest(i).affine_inverse())
	var stand := _posed_bounds(skel, binds, sample, scale)
	m["height"] = snappedf(stand[1], 0.01)
	var worst_floor := 0.0
	var worst_clip := ""
	for clip in lib.get_animation_list():
		var anim := lib.get_animation(clip)
		for u in [0.0, 0.5, 1.0]:
			ap.play(clip)
			ap.seek(anim.length * u * 0.999, true)
			ap.pause()
			skel.force_update_all_bone_transforms()
			var ok := true
			for i in skel.get_bone_count():
				if not skel.get_bone_global_pose(i).origin.is_finite():
					ok = false
			if not ok:
				errors.append(tag + "el clip %s produce huesos no finitos" % clip)
				break
			if clip in ["idle", "walk", "run", "crouch_idle", "crouch_walk", "landing", "drive_sit"]:
				var b := _posed_bounds(skel, binds, sample, scale)
				if clip == "drive_sit":
					m["seated_height"] = snappedf(b[1], 0.01)
				elif b[0] < worst_floor:
					worst_floor = b[0]
					worst_clip = clip
	m["clips_tested"] = lib.get_animation_list().size()
	m["deepest_below_floor"] = snappedf(worst_floor, 0.01)
	if worst_floor < -0.12:
		errors.append(tag + "en %s el cuerpo baja %.2f m bajo el suelo" % [worst_clip, -worst_floor])
	elif worst_floor < -0.06:
		warnings.append(tag + "en %s el cuerpo baja %.2f m bajo el suelo" % [worst_clip, -worst_floor])
	var playable: bool = "player-controller" in manifest.get("systems", [])
	if m.has("seated_height") and float(m.seated_height) > SEATED_MAX:
		(errors if playable else warnings).append(tag + "sentado mide %.2f m: no cabe en un vehículo (máx. %.2f)" % [m.seated_height, SEATED_MAX])
	ap.stop()
	ap.queue_free()
	skel.reset_bone_poses()


## Mínimo y máximo en Y (m, con escala) del cuerpo deformado en la pose actual.
func _posed_bounds(skel: Skeleton3D, binds: Array, sample: Array, scale: float) -> Array:
	var poses := []
	for i in skel.get_bone_count():
		poses.append(skel.get_bone_global_pose(i) * binds[i])
	var lo := INF
	var hi := -INF
	for s in sample:
		var p: Vector3 = (poses[s[1][0]] * s[0]) * float(s[2][0])
		if s[2][1] > 0.001:
			p += (poses[s[1][1]] * s[0]) * float(s[2][1])
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	return [lo * scale, hi * scale]


# --- Vehículos -------------------------------------------------------------------

func _vehicle(node: Node3D, gen: GDScript, params: Dictionary, m: Dictionary, errors: Array, warnings: Array, tag: String) -> void:
	var spec := {}
	if gen.has_method("key"):
		spec = VK.spec_of(Catalog.spec(gen.key(params), params))
	else:
		warnings.append(tag + "el generador no expone key(): no se compara con la ficha del catálogo")
	if node.find_children("*", "CollisionObject3D", true, false).size() > 0:
		errors.append(tag + "el modelo no debe traer colisiones (las crea vehicle.gd)")
	var wheels := {}
	for wn in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var w: Node3D = node.get_node_or_null(wn)
		if w == null or w.get_parent() != node:
			errors.append(tag + "falta el nodo %s como hijo directo de la raíz" % wn)
			continue
		var spin: Node3D = w.get_node_or_null("Spin")
		if spin == null or _meshes(spin).is_empty():
			errors.append(tag + "%s necesita un hijo \"Spin\" con la malla de la rueda" % wn)
			continue
		wheels[wn] = w.position
		var wb: AABB = (_meshes(spin)[0] as MeshInstance3D).get_aabb()
		var radius := wb.size.y * 0.5
		if absf(wb.get_center().y) > 0.01 or absf(wb.get_center().z) > 0.01:
			errors.append(tag + "%s: la malla no está centrada en el eje de giro" % wn)
		if absf(w.position.y - radius) > 0.02:
			errors.append(tag + "%s: el centro (y = %.2f) no coincide con el radio (%.2f): la rueda no apoya en el suelo" % [wn, w.position.y, radius])
		if not spec.is_empty() and absf(radius - float(spec.wheel_radius)) > 0.02:
			errors.append(tag + "%s: radio %.2f distinto del de la ficha (%.2f)" % [wn, radius, spec.wheel_radius])
		if absf(wb.size.z - wb.size.y) > 0.02:
			errors.append(tag + "%s: la rueda no es redonda en el plano de giro (eje de rotación debe ser X)" % wn)
	if wheels.size() == 4:
		var fl: Vector3 = wheels.Wheel_FL
		var fr: Vector3 = wheels.Wheel_FR
		var rl: Vector3 = wheels.Wheel_RL
		var rr: Vector3 = wheels.Wheel_RR
		if fl.x <= 0.0 or fr.x >= 0.0 or fl.z <= 0.0 or rl.z >= 0.0:
			errors.append(tag + "ruedas mal ubicadas: FL debe ir en +X +Z (izquierda adelante)")
		if absf(fl.x + fr.x) > 0.005 or absf(rl.x + rr.x) > 0.005 or absf(fl.z - fr.z) > 0.005 or absf(rl.z - rr.z) > 0.005:
			errors.append(tag + "ejes asimétricos")
		m["track"] = snappedf(fl.x - fr.x, 0.001)
		m["wheelbase"] = snappedf(fl.z - rl.z, 0.001)
		if not spec.is_empty():
			if absf(float(m.track) - float(spec.track)) > 0.005 or absf(float(m.wheelbase) - float(spec.wheelbase)) > 0.005:
				errors.append(tag + "trocha o distancia entre ejes distintas de la ficha")
			if absf(fl.z + rl.z) > 0.005:
				errors.append(tag + "el origen no está centrado entre los ejes")
	for group in ["Headlights", "BrakeLights"]:
		var g: Node = node.find_child(group, true, false)
		if g == null or g.get_child_count() == 0:
			errors.append(tag + "falta el nodo %s con sus luces" % group)
			continue
		var shared: Material = null
		for ch in g.get_children():
			var mi := ch as MeshInstance3D
			if mi == null or not (mi.material_override is StandardMaterial3D) or not (mi.material_override as StandardMaterial3D).emission_enabled:
				errors.append(tag + "%s: cada luz debe ser MeshInstance3D con material_override emisivo" % group)
				break
			if shared != null and mi.material_override != shared:
				errors.append(tag + "%s: las luces deben compartir un mismo material" % group)
				break
			shared = mi.material_override
			var z: float = (mi.global_transform * mi.get_aabb()).get_center().z
			if (group == "Headlights" and z <= 0.0) or (group == "BrakeLights" and z >= 0.0):
				errors.append(tag + "%s en el extremo equivocado: el frente es +Z" % group)
				break
	if spec.is_empty():
		return
	if float(spec.seat[0]) <= 0.0:
		errors.append(tag + "el conductor debe ir a la izquierda (+X)")
	var headroom: float = float(spec.roof_y) - (float(spec.seat[1]) - DRIVER_FEET_BELOW_SEAT)
	m["seat_headroom"] = snappedf(headroom, 0.01)
	if headroom < SEATED_MAX:
		errors.append(tag + "solo %.2f m entre los pies del conductor y el techo: no cabe un personaje sentado (mín. %.2f)" % [headroom, SEATED_MAX])
	var body := AABB()
	var first := true
	for box in VK.collision_boxes(spec):
		var b := AABB((box[1] as Vector3) - (box[0] as Vector3) * 0.5, box[0])
		body = b if first else body.merge(b)
		first = false
	var dims: Array = m.dimensions
	m["collision_size"] = [snappedf(body.size.x, 0.01), snappedf(body.size.y, 0.01), snappedf(body.size.z, 0.01)]
	if absf(body.size.z - float(dims[2])) > 0.5 or body.size.x > float(dims[0]) + 0.05 or body.end.y > float(dims[1]) + 0.05:
		errors.append(tag + "las cajas de colisión %s no calzan con el modelo %s" % [m.collision_size, dims])
	if String(spec.plate) != "" and (node.find_child("PlateFront", true, false) == null or node.find_child("PlateRear", true, false) == null):
		errors.append(tag + "faltan las patentes (PlateFront / PlateRear)")
	if "lightbar" in spec.features and node.get_node_or_null("Lightbar") == null:
		errors.append(tag + "la ficha pide baliza y falta el nodo Lightbar")
	if spec.get("extra_axles", []).size() > 0:
		m["extra_axles"] = spec.extra_axles.size()
	# Articulado: nodo Trailer con origen en la rótula y su tercer eje adentro.
	var joint := VK.joint_z(spec)
	if not is_nan(joint):
		var trailer: Node3D = node.get_node_or_null("Trailer")
		if trailer == null or absf(trailer.position.z - joint) > 0.01:
			errors.append(tag + "bus articulado sin nodo Trailer en la rótula (z = %.2f)" % joint)
		elif trailer.find_children("WheelExtra_*", "Node3D", true, false).is_empty() or trailer.get_node_or_null("TrailerBody") == null:
			errors.append(tag + "el Trailer debe contener su cuerpo (TrailerBody) y sus ruedas (WheelExtra_*)")
		m["joint_z"] = snappedf(joint, 0.01)
