extends SceneTree
## Auditoría independiente del mundo (agente verificador). Solo lectura: carga
## main.tscn, vuelca a JSON la geometría que importa para revisar precisión
## espacial y toma capturas de inspección. El análisis lo hace
## tools/qa/audit_world.py sobre el volcado.
## Uso: tools/qa/audit_world.sh [--no-shots] [--shots=<grupo>] [--shot-tag=<tag>] [--lighting=<preset>]
## Salida: <scratch>/audit_dump.json, screenshots/audit_*.png, "[audit] fin".

## Superficies horizontales (normal hacia arriba) bajo esta altura se vuelcan
## triángulo a triángulo para buscar z-fighting en la capa de suelo.
const GROUND_MAX_Y := 1.2
## Capturas: nombre, cámara, punto mirado.
const SHOTS := [
	["audit_pa_aerea", Vector3(330.0, 140.0, -200.0), Vector3(259.0, 0.0, -318.0)],
	["audit_pa_cenital", Vector3(259.0, 330.0, -317.0), Vector3(259.0, 0.0, -318.0)],
	["audit_pa_peatonal_sur", Vector3(268.0, 1.7, -245.0), Vector3(259.0, 4.0, -318.0)],
	["audit_pa_catedral", Vector3(205.0, 1.7, -300.0), Vector3(152.0, 10.0, -308.0)],
	["audit_pa_esquina_ne", Vector3(345.0, 1.7, -395.0), Vector3(300.0, 3.0, -360.0)],
	["audit_uchile_alameda", Vector3(205.0, 1.7, 392.0), Vector3(213.0, 8.0, 424.0)],
	["audit_uchile_aerea", Vector3(260.0, 90.0, 350.0), Vector3(213.0, 0.0, 420.0)],
	["audit_entel_aerea", Vector3(-200.0, 110.0, 360.0), Vector3(-258.0, 20.0, 438.0)],
	["audit_entel_peatonal", Vector3(-240.0, 1.7, 405.0), Vector3(-258.0, 30.0, 438.0)],
	["audit_cruce_bandera_huerfanos", Vector3(104.0, 9.0, -92.0), Vector3(91.0, 0.0, -104.0)],
	["audit_cruce_morande_agustinas", Vector3(-6.0, 9.0, 48.0), Vector3(-19.0, 0.0, 36.0)],
	["audit_cruce_monjitas_sanantonio", Vector3(455.0, 9.0, -392.0), Vector3(441.0, 0.0, -406.0)],
	["audit_calle_peatonal_huerfanos", Vector3(75.0, 1.7, -101.0), Vector3(120.0, 1.0, -108.0)],
	["audit_alameda_oriente", Vector3(100.0, 25.0, 380.0), Vector3(300.0, 0.0, 410.0)],
	["audit_alameda_bandejon", Vector3(-150.0, 1.7, 462.0), Vector3(0.0, 2.0, 424.0)],
	["audit_muro_agustinas_poniente", Vector3(-490.0, 1.7, 96.0), Vector3(-570.0, 1.5, 94.0)],
	["audit_muro_huerfanos_oriente", Vector3(530.0, 1.7, -160.0), Vector3(610.0, 1.5, -163.0)],
	["audit_pa_arboleda_peatonal", Vector3(259.0, 1.7, -270.0), Vector3(259.0, 3.0, -330.0)],
	["audit_cenital_centro", Vector3(60.0, 520.0, -60.0), Vector3(60.0, 0.0, -61.0)],
	["audit_cenital_cuadras", Vector3(120.0, 120.0, -150.0), Vector3(120.0, 0.0, -151.0)],
	# Barrio Cívico (filtro --shots=civ).
	["audit_civ_moneda_norte_peatonal", Vector3(-58.0, 1.7, 150.0), Vector3(-51.0, 7.0, 184.0)],
	["audit_civ_moneda_norte_esquina", Vector3(-5.0, 1.7, 165.0), Vector3(-40.0, 6.0, 190.0)],
	["audit_civ_moneda_sur_peatonal", Vector3(-45.0, 1.7, 335.0), Vector3(-50.0, 7.0, 288.0)],
	["audit_civ_aerea_barrio", Vector3(-40.0, 260.0, 520.0), Vector3(-50.0, 0.0, 230.0)],
	["audit_civ_cenital", Vector3(-50.0, 430.0, 231.0), Vector3(-50.0, 0.0, 230.0)],
	["audit_civ_aerea_norte", Vector3(-20.0, 90.0, 60.0), Vector3(-80.0, 0.0, 170.0)],
	["audit_civ_cclm_pozo_poniente", Vector3(-74.0, 9.0, 342.0), Vector3(-81.9, -3.0, 326.3)],
	["audit_civ_cclm_pozo_oriente", Vector3(7.0, 9.0, 332.0), Vector3(-0.2, -3.0, 315.9)],
	["audit_civ_alameda_bancoestado", Vector3(30.0, 6.0, 410.0), Vector3(82.0, 12.0, 330.0)],
	["audit_civ_hacienda_teatinos", Vector3(-118.0, 1.7, 120.0), Vector3(-165.0, 12.0, 150.0)],
	["audit_civ_morande_peatonal", Vector3(10.0, 1.7, 120.0), Vector3(5.0, 4.0, 260.0)],
	# Comparación de iluminación (filtro --shots=luz; sufijo con --shot-tag=<tag>).
	["luz_moneda_sur_sol", Vector3(-45.0, 1.7, 335.0), Vector3(-50.0, 7.0, 288.0)],
	["luz_moneda_norte_sombra", Vector3(-58.0, 1.7, 150.0), Vector3(-51.0, 7.0, 184.0)],
	["luz_calle_vereda", Vector3(-118.0, 1.7, 120.0), Vector3(-165.0, 12.0, 150.0)],
	["luz_cordillera", Vector3(150.0, 25.0, 395.0), Vector3(1000.0, 160.0, 330.0)],
	["luz_alameda_oriente", Vector3(60.0, 1.8, 402.0), Vector3(260.0, 9.0, 418.0)],
]

var _no_shots := false
var _shots_filter := ""
var _shot_tag := ""
## Presets de luz a recorrer en caliente en una sola corrida (--lighting-list=a,b,c):
## cada uno saca las tomas "luz_*" con su nombre como sufijo.
var _lighting_list: PackedStringArray = []
var _no_walk := false
var _curb := false
## Diagnóstico cuadro a cuadro de rutas puntuales: [nombre, desde, hasta].
const WALK_DIAG := [
	["CCLM_oriente_bajar_escalinata", Vector2(-2.2, 327.0), Vector2(-2.2, 311.0)],
	["CCLM_oriente_subir_escalinata", Vector2(-2.2, 311.0), Vector2(-2.2, 328.0)],
]
## Cámaras para medir FPS: nombre, posición, punto mirado.
const FPS_VIEWS := [
	["alameda_peatonal", Vector3(-160.0, 2.2, 437.0), Vector3(0.0, 2.0, 398.0)],
	["aerea_barrio_civico", Vector3(-40.0, 260.0, 520.0), Vector3(-50.0, 0.0, 230.0)],
	["plaza_armas_peatonal", Vector3(268.0, 1.7, -250.0), Vector3(259.0, 4.0, -318.0)],
	["cenital_centro", Vector3(60.0, 520.0, -60.0), Vector3(60.0, 0.0, -61.0)],
]
## Rutas peatonales explícitas (inicio, fin) además de las generadas por calle.
const WALK_ROUTES := [
	["PlazaArmas_diagonal", Vector2(205.0, -365.0), Vector2(315.0, -268.0)],
	["PlazaArmas_NS", Vector2(259.0, -385.0), Vector2(262.0, -245.0)],
	["Ciudadania_NS", Vector2(-45.0, 295.0), Vector2(-40.0, 395.0)],
	["Constitucion_EO", Vector2(-110.0, 120.0), Vector2(-20.0, 125.0)],
	["Alameda_cruce_1", Vector2(-150.0, 385.0), Vector2(-152.0, 445.0)],
	["Alameda_cruce_2", Vector2(60.0, 375.0), Vector2(58.0, 430.0)],
	["Alameda_cruce_3", Vector2(260.0, 385.0), Vector2(258.0, 440.0)],
	["Ahumada_paseo", Vector2(250.0, 160.0), Vector2(262.0, -60.0)],
	["Huerfanos_paseo", Vector2(60.0, -98.0), Vector2(240.0, -125.0)],
	["Estado_paseo", Vector2(330.0, -60.0), Vector2(338.0, -200.0)],
]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--no-shots":
			_no_shots = true
		elif a.begins_with("--shots="):
			_shots_filter = a.substr(8)
		elif a.begins_with("--shot-tag="):
			_shot_tag = "_" + a.substr(11)
		elif a == "--no-walk":
			_no_walk = true
		elif a == "--curb":
			_curb = true
		elif a.begins_with("--lighting-list="):
			_lighting_list = a.substr(16).split(",")
	var out_path := OS.get_environment("AUDIT_DUMP")
	if out_path.is_empty():
		out_path = ProjectSettings.globalize_path("res://screenshots/audit_dump.json")

	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame

	var wm = main.world_manager
	var dump := {
		"roads": _dump_roads(wm.road_system),
		"occupancy": {"boxes": _dump_boxes(wm.occupancy), "circles": _dump_circles(wm.occupancy)},
		"ground": [],
		"volumes": [],
		"points": _dump_points(wm.world_root),
		"multimesh": _dump_multimesh(wm.world_root),
		"actors": _dump_actors(main),
	}
	_dump_meshes(wm.world_root, dump)
	dump["collision_bodies"] = _dump_collision_bodies(wm.world_root)
	dump["heightmap"] = _collision_heightmap(main, wm.importer.bounds_local)
	dump["fps"] = await _measure_fps(main, wm.world_root)
	if not _no_walk:
		dump["walk"] = await _walk_test(main, wm.road_system)
		dump["walk_diag"] = await _walk_diag(main)
	if _curb:
		dump["curb"] = await _curb_test(main, wm.road_system)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(dump))
	f.close()
	print("[audit] dump ", out_path, " ground=", dump.ground.size(), " volumes=", dump.volumes.size())

	if not _lighting_list.is_empty():
		await _shoot_lighting_list(main)
		print("[audit] fin")
		quit(0)
		return

	if not _no_shots:
		var cam := Camera3D.new()
		cam.far = 3200.0
		main.add_child(cam)
		cam.current = true
		for s in SHOTS:
			if not _shots_filter.is_empty() and not str(s[0]).contains(_shots_filter):
				continue
			await _capture(cam, s[1], s[2], 4, "res://screenshots/%s%s.png" % [s[0], _shot_tag])
	print("[audit] fin")
	quit(0)


func _shoot_lighting_list(main: Node) -> void:
	var presets = load("res://scripts/lighting/lighting_presets.gd")
	var lp = load("res://scripts/lowpoly.gd")
	var cloud_script = load("res://scripts/sky/cloud_layer.gd")
	var rig: Node = main.get_node_or_null("LightingRig")
	var cam := Camera3D.new()
	cam.far = 3200.0
	main.add_child(cam)
	cam.current = true
	for preset in _lighting_list:
		# "defecto": toma el preset con que arrancó el juego, sin aplicar nada.
		var prof: Resource = presets.by_name("cinematic" if preset == "defecto" else preset)
		if preset != "defecto":
			rig.apply(prof)
		for n in main.get_children():
			if preset == "defecto":
				break
			if n.get_script() == cloud_script:
				for mi in n.find_children("*", "MeshInstance3D", true, false):
					mi.material_override = lp.mat(prof.sky_cloud_color, 0.03, 12.0)
		for s in SHOTS:
			if not str(s[0]).begins_with("luz_"):
				continue
			await _capture(cam, s[1], s[2], 6, "res://screenshots/%s_%s.png" % [s[0], preset])


## Captura desde `cam`. El jugador y los autos toman la cámara con make_current()
## (al nacer, al bajarse del auto, al activarse la cámara del vehículo), así que
## se reafirma en cada cuadro y se verifica al final: si otra cámara quedó activa
## la captura sale con la vista del jugador, todas iguales, y se marca INVÁLIDA.
## El HUD (CanvasLayer) se oculta para que no tape la vista.
func _capture(cam: Camera3D, from: Vector3, to: Vector3, frames: int, path: String) -> void:
	var hidden: Array = []
	for n in root.find_children("*", "CanvasLayer", true, false):
		if n.visible:
			n.visible = false
			hidden.append(n)
	cam.look_at_from_position(from, to)
	for i in frames:
		cam.current = true
		await process_frame
	var active := root.get_camera_3d()
	var img := root.get_texture().get_image()
	for n in hidden:
		n.visible = true
	if active != cam:
		push_error("[audit] captura INVÁLIDA %s: cámara activa %s" % [path, active.get_path() if active else "ninguna"])
		return
	img.save_png(ProjectSettings.globalize_path(path))
	print("[audit] saved %s" % path.trim_prefix("res://"))


## Cuerpos estáticos del mundo: forma, tope en Y y AABB, para buscar colisiones
## invisibles o más grandes que su malla.
func _dump_collision_bodies(world_root: Node3D) -> Array:
	var out := []
	for cs in world_root.find_children("*", "CollisionShape3D", true, false):
		if cs.shape == null or cs.disabled:
			continue
		var body := cs.get_parent()
		if not (body is StaticBody3D):
			continue
		var xf: Transform3D = cs.global_transform
		var e := {"path": str(world_root.get_path_to(cs)), "shape": cs.shape.get_class()}
		if cs.shape is BoxShape3D:
			var h: Vector3 = (cs.shape as BoxShape3D).size * 0.5
			var bb := AABB(-h, h * 2.0)
			var wb: AABB = xf * bb
			e["aabb"] = [wb.position.x, wb.position.y, wb.position.z, wb.end.x, wb.end.y, wb.end.z]
		elif cs.shape is ConcavePolygonShape3D:
			var f: PackedVector3Array = (cs.shape as ConcavePolygonShape3D).get_faces()
			e["faces"] = f.size() / 3
			if f.size() > 0:
				var wb := AABB(xf * f[0], Vector3.ZERO)
				for v in f:
					wb = wb.expand(xf * v)
				e["aabb"] = [wb.position.x, wb.position.y, wb.position.z, wb.end.x, wb.end.y, wb.end.z]
		out.append(e)
	return out


## Mapa de alturas de la colisión del suelo (rayos verticales cada 1 m desde
## y = 1.2 hasta y = −0.4). −9 = sin suelo. Sirve para escalones y bordes.
func _collision_heightmap(main: Node3D, bounds: Dictionary) -> Dictionary:
	var space := main.get_world_3d().direct_space_state
	var x0 := floorf(float(bounds.get("west_x", -440.0))) - 30.0
	var x1 := ceilf(float(bounds.get("east_x", 480.0))) + 30.0
	var z0 := floorf(float(bounds.get("north_z", -490.0))) - 30.0
	var z1 := ceilf(float(bounds.get("south_z", 425.0))) + 60.0
	var nx := int(x1 - x0)
	var nz := int(z1 - z0)
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	var q := PhysicsRayQueryParameters3D.new()
	q.collide_with_areas = false
	q.hit_from_inside = false
	var colliders := {}
	var ids := PackedInt32Array()
	ids.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			var x := x0 + float(ix) + 0.5
			var z := z0 + float(iz) + 0.5
			q.from = Vector3(x, 1.2, z)
			q.to = Vector3(x, -0.4, z)
			var hit := space.intersect_ray(q)
			var k := iz * nx + ix
			if hit.is_empty():
				hs[k] = -9.0
				ids[k] = -1
			else:
				hs[k] = hit.position.y
				var c: Node = hit.collider
				var key := str(c.get_path())
				if not colliders.has(key):
					colliders[key] = colliders.size()
				ids[k] = colliders[key]
	var names := []
	names.resize(colliders.size())
	for key in colliders:
		names[colliders[key]] = key
	return {"x0": x0, "z0": z0, "nx": nx, "nz": nz,
		"h": Marshalls.raw_to_base64(hs.to_byte_array()), "ids": Marshalls.raw_to_base64(ids.to_byte_array()), "colliders": names}


## FPS por vista (2 s cada una) más llamadas de dibujo y primitivas, y
## triángulos por nodo de primer nivel del mundo.
func _measure_fps(main: Node3D, world_root: Node3D) -> Dictionary:
	var cam := Camera3D.new()
	cam.far = 3200.0
	main.add_child(cam)
	cam.current = true
	var views := {}
	for v in FPS_VIEWS:
		cam.look_at_from_position(v[1], v[2])
		for i in 20:
			await process_frame
		var t0 := Time.get_ticks_msec()
		var frames := 0
		while Time.get_ticks_msec() < t0 + 2000:
			await process_frame
			frames += 1
		views[v[0]] = {
			"fps": snappedf(frames / (float(Time.get_ticks_msec() - t0) / 1000.0), 0.1),
			"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitivas": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		}
	cam.queue_free()
	var tris := {}
	for child in world_root.get_children():
		var n := 0
		for mi in child.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh:
				for s in mi.mesh.get_surface_count():
					var a: Array = mi.mesh.surface_get_arrays(s)
					var idx = a[Mesh.ARRAY_INDEX]
					n += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		var cfaces := 0
		for cs in child.find_children("*", "CollisionShape3D", true, false):
			if cs.shape is ConcavePolygonShape3D:
				cfaces += (cs.shape as ConcavePolygonShape3D).get_faces().size() / 3
		tris[str(child.name)] = {"triangulos": n, "caras_colision": cfaces}
	print("[audit] fps ", JSON.stringify(views))
	return {"vistas": views, "por_nodo": tris}


## Caminantes de prueba con la cápsula del jugador (r 0.35, alto 1.8, 60°, snap
## 0.3) y de un NPC chico (r 0.28, ángulo según npc_body.gd). Recorren rutas
## calzada → vereda → interior a 4 m/s; se anota dónde se detienen y contra qué.
func _walk_test(main: Node3D, rs: RefCounted) -> Array:
	var routes := []
	for r in WALK_ROUTES:
		routes.append(r)
	var k := 0
	for seg in rs.driveable_segments:
		var pts: PackedVector2Array = seg.points
		if seg.length < 40.0:
			continue
		k += 1
		if k % 3 != 0:
			continue
		var mid := pts[pts.size() / 2]
		var i := clampi(pts.size() / 2, 1, pts.size() - 1)
		var d := (pts[i] - pts[i - 1]).normalized()
		var n := Vector2(-d.y, d.x)
		routes.append(["%s_%d_a" % [seg.name, seg.id], mid, mid + n * 24.0])
		routes.append(["%s_%d_b" % [seg.name, seg.id], mid, mid - n * 24.0])
	var kinds := [["jugador", 0.35, 1.8, deg_to_rad(60.0)],
		["npc", 0.28, 1.4, clampf(acos(clampf((0.28 - 0.145) / 0.28, 0.0, 1.0)) + deg_to_rad(6.0), deg_to_rad(45.0), deg_to_rad(75.0))]]
	var walkers := []
	var root3d := Node3D.new()
	root3d.name = "AuditWalkers"
	main.add_child(root3d)
	for r in routes:
		for kd in kinds:
			var b := CharacterBody3D.new()
			b.collision_layer = 0
			b.collision_mask = 1
			b.floor_max_angle = kd[3]
			b.floor_snap_length = 0.3
			var cs := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = kd[1]
			cap.height = kd[2]
			cs.shape = cap
			cs.position.y = kd[2] * 0.5
			b.add_child(cs)
			root3d.add_child(b)
			var a: Vector2 = r[1]
			b.global_position = Vector3(a.x, 0.6, a.y)
			walkers.append({"body": b, "route": r[0], "kind": kd[0], "from": a, "to": r[2], "hist": [], "stuck": null, "done": false})
	for i in 6:
		await physics_frame
	var t := 0.0
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	while t < 9.0:
		await physics_frame
		t += dt
		for w in walkers:
			if w.done or w.stuck != null:
				continue
			var b: CharacterBody3D = w.body
			var p2 := Vector2(b.global_position.x, b.global_position.z)
			var to: Vector2 = w.to
			if p2.distance_to(to) < 0.8:
				w.done = true
				continue
			var dir := (to - p2).normalized()
			var vy := b.velocity.y - 9.8 * dt if not b.is_on_floor() else -0.5
			b.velocity = Vector3(dir.x * 4.0, vy, dir.y * 4.0)
			b.move_and_slide()
			w.hist.append(p2)
			if w.hist.size() > 36:
				w.hist.pop_front()
				if (w.hist[0] as Vector2).distance_to(p2) < 0.25:
					var info := {"pos": [snappedf(p2.x, 0.1), snappedf(b.global_position.y, 0.01), snappedf(p2.y, 0.1)]}
					for c in b.get_slide_collision_count():
						var col := b.get_slide_collision(c)
						var nrm := col.get_normal()
						if nrm.y > 0.95:
							continue
						info["contra"] = str(col.get_collider().get_path()).replace(str(main.get_path()), "")
						info["punto_y"] = snappedf(col.get_position().y, 0.01)
						info["normal_y"] = snappedf(nrm.y, 0.02)
						break
					w.stuck = info
	var out := []
	for w in walkers:
		var b: CharacterBody3D = w.body
		var p2 := Vector2(b.global_position.x, b.global_position.z)
		out.append({"ruta": w.route, "tipo": w.kind, "desde": [w.from.x, w.from.y], "hasta": [w.to.x, w.to.y],
			"llego": w.done, "fin": [snappedf(p2.x, 0.1), snappedf(b.global_position.y, 0.01), snappedf(p2.y, 0.1)],
			"trabado": w.stuck})
	root3d.queue_free()
	return out


## Recorre WALK_DIAG con la cápsula del jugador y anota, cuadro a cuadro, la
## posición y TODAS las colisiones (también las de suelo) cuando deja de avanzar.
func _walk_diag(main: Node3D) -> Array:
	var out := []
	for r in WALK_DIAG:
		var b := CharacterBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.floor_max_angle = deg_to_rad(60.0)
		b.floor_snap_length = 0.3
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.8
		cs.shape = cap
		cs.position.y = 0.9
		b.add_child(cs)
		main.add_child(b)
		var a: Vector2 = r[1]
		var to: Vector2 = r[2]
		b.global_position = Vector3(a.x, 0.4, a.y)
		var log := []
		var last := Vector2(INF, INF)
		var still := 0
		var dt := 1.0 / float(Engine.physics_ticks_per_second)
		for f in 360:
			await physics_frame
			var p2 := Vector2(b.global_position.x, b.global_position.z)
			if p2.distance_to(to) < 0.8:
				break
			var dir := (to - p2).normalized()
			var vy := b.velocity.y - 9.8 * dt if not b.is_on_floor() else -0.5
			b.velocity = Vector3(dir.x * 4.0, vy, dir.y * 4.0)
			b.move_and_slide()
			still = still + 1 if p2.distance_to(last) < 0.01 else 0
			last = p2
			if still == 30 or f % 30 == 0:
				var cols := []
				for c in b.get_slide_collision_count():
					var col := b.get_slide_collision(c)
					cols.append({"cuerpo": str(col.get_collider().get_path()).get_file(), "punto": [snappedf(col.get_position().x, 0.01), snappedf(col.get_position().y, 0.01), snappedf(col.get_position().z, 0.01)],
						"normal": [snappedf(col.get_normal().x, 0.01), snappedf(col.get_normal().y, 0.01), snappedf(col.get_normal().z, 0.01)]})
				log.append({"f": f, "pos": [snappedf(p2.x, 0.01), snappedf(b.global_position.y, 0.01), snappedf(p2.y, 0.01)],
					"en_suelo": b.is_on_floor(), "en_muro": b.is_on_wall(), "vel": [snappedf(b.velocity.x, 0.01), snappedf(b.velocity.y, 0.01), snappedf(b.velocity.z, 0.01)], "colisiones": cols})
		var pf := Vector2(b.global_position.x, b.global_position.z)
		out.append({"ruta": r[0], "llego": pf.distance_to(to) < 0.8, "fin": [snappedf(pf.x, 0.01), snappedf(b.global_position.y, 0.01), snappedf(pf.y, 0.01)], "log": log})
		b.queue_free()
	return out


## Sedán contra una solera recta: de frente a 10 y 25 km/h y rozando a 5° y 8°.
## Mide altura máxima/final, velocidad vertical máxima, inclinación y si queda
## detenido. Usa el spawner del juego sin modificarlo.
func _curb_test(main: Node3D, rs: RefCounted) -> Array:
	var presets = load("res://scripts/vehicles/vehicle_presets.gd")
	var spawner = load("res://scripts/world/vehicle_spawner.gd")
	# Tramo recto de 7–10 m de ancho y > 60 m, dentro del sector.
	var best: Dictionary = {}
	for seg in rs.driveable_segments:
		var pts: PackedVector2Array = seg.points
		if float(seg.width) < 7.0 or float(seg.width) > 10.0 or seg.length < 60.0:
			continue
		var straight := pts[0].distance_to(pts[pts.size() - 1]) / float(seg.length)
		var mid := pts[pts.size() / 2]
		if straight > 0.995 and absf(mid.x) < 380.0 and absf(mid.y + 30.0) < 380.0:
			if best.is_empty() or seg.length > best.length:
				best = seg
	if best.is_empty():
		return []
	var p: PackedVector2Array = best.points
	var d := (p[p.size() - 1] - p[0]).normalized()
	var n := Vector2(-d.y, d.x)
	var c := (p[0] + p[p.size() - 1]) * 0.5
	var half := float(best.width) * 0.5
	# La subida aislada de frente la prueba stgo-b0; aquí va la solera REAL del
	# mundo: roce en paralelo (sedán y bus) y una subida de frente de control.
	var cases := [["sedan_roce_30_5g", 30.0, 5.0, "sedan"], ["bus_roce_30_5g", 30.0, 5.0, "bus"],
		["sedan_roce_50_8g", 50.0, 8.0, "sedan"], ["sedan_frente_25", 25.0, 90.0, "sedan"]]
	var out := []
	var k := 0
	for cs in cases:
		k += 1
		var ang := deg_to_rad(float(cs[2]))
		var heading := (d * cos(ang) + n * sin(ang)).normalized()
		var start: Vector2
		if float(cs[2]) > 45.0:
			start = c + d * (float(k) * 12.0 - 30.0) - n * (half - 1.4)
		else:
			start = c - d * 30.0 + d * float(k) * 3.0 + n * (half - 1.2 - (1.4 if cs[3] == "bus" else 0.0))
		var yaw := rad_to_deg(atan2(heading.x, heading.y))
		var cfg: Resource = presets.bus() if cs[3] == "bus" else presets.sedan()
		var car: RigidBody3D = spawner.spawn_vehicle(main, cfg, Vector3(start.x, 0.75 if cs[3] != "bus" else 1.2, start.y), yaw, "AuditSolera_%s" % cs[0])
		for i in 3:
			await physics_frame
		var v := float(cs[1]) / 3.6
		car.linear_velocity = Vector3(heading.x * v, 0.0, heading.y * v)
		car.ai_enabled = true
		car.can_sleep = false
		var ymax := -INF
		var vymax := 0.0
		var upmin := 1.0
		var stopped := 0.0
		var t := 0.0
		var dt := 1.0 / float(Engine.physics_ticks_per_second)
		var y0 := car.global_position.y
		var settled := false
		while t < 4.0:
			car.ai_throttle = 0.45
			car.ai_brake = 0.0
			car.ai_steer = 0.0
			await physics_frame
			t += dt
			if not settled and t > 0.35:
				settled = true
				y0 = car.global_position.y
				ymax = y0
			if settled:
				ymax = maxf(ymax, car.global_position.y)
			if settled:
				vymax = maxf(vymax, absf(car.linear_velocity.y))
			upmin = minf(upmin, car.global_transform.basis.y.y)
			if car.linear_velocity.length() < 0.3 and t > 0.5:
				stopped += dt
		var pe := Vector2(car.global_position.x, car.global_position.z)
		out.append({"caso": cs[0], "calle": best.name, "ancho": best.width, "inicio": [snappedf(start.x, 0.1), snappedf(start.y, 0.1)],
			"fin": [snappedf(pe.x, 0.1), snappedf(car.global_position.y, 0.02), snappedf(pe.y, 0.1)],
			"subio_m": snappedf(car.global_position.y - y0, 0.02), "y_max_sobre_inicio": snappedf(ymax - y0, 0.02),
			"vy_max": snappedf(vymax, 0.01), "inclinacion_max_deg": snappedf(rad_to_deg(acos(clampf(upmin, -1.0, 1.0))), 0.1),
			"detenido_s": snappedf(stopped, 0.01), "vel_final_kmh": snappedf(car.linear_velocity.length() * 3.6, 0.1),
			"cruzo_solera": absf((pe - c).dot(n)) > half + 0.5})
		car.queue_free()
		await physics_frame
	print("[audit] solera ", JSON.stringify(out))
	return out


func _dump_roads(rs: RefCounted) -> Array:
	var out := []
	var keep := {}
	for s in rs.driveable_segments:
		keep[s.id] = true
	for s in rs.segments:
		var pts := []
		for p in s.points:
			pts.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
		out.append({
			"id": s.id, "osm_id": s.osm_id, "name": s.name, "highway": s.highway,
			"width": s.width, "oneway": s.oneway, "lanes": s.lanes,
			"driveable": keep.has(s.id), "pedestrian": s.is_pedestrian,
			"points": pts, "node_ids": s.node_ids,
		})
	return out


func _dump_boxes(occ: RefCounted) -> Array:
	var out := []
	for b in occ.boxes:
		out.append({"kind": b.kind, "center": [b.center.x, b.center.y], "half": [b.half.x, b.half.y],
			"rot_deg": rad_to_deg(atan2(float(b.sin_a), float(b.cos_a))), "allow_inside": b.allow_inside})
	return out


func _dump_circles(occ: RefCounted) -> Array:
	var out := []
	for c in occ.circles:
		out.append({"kind": c.kind, "pos": [c.pos.x, c.pos.y], "r": c.radius})
	return out


func _dump_points(world_root: Node3D) -> Array:
	var out := []
	for path in ["TrafficLightSystem", "SantiagoUrbanDetails"]:
		var grp := world_root.get_node_or_null(path)
		if grp == null:
			continue
		for sub in grp.get_children():
			var items: Array = sub.get_children() if path == "SantiagoUrbanDetails" else [sub]
			for c in items:
				if c is Node3D:
					var p := (c as Node3D).global_position
					out.append({"group": "%s/%s" % [path, sub.name] if path == "SantiagoUrbanDetails" else path,
						"name": str(c.name), "pos": [p.x, p.y, p.z]})
	return out


func _dump_multimesh(world_root: Node3D) -> Array:
	var out := []
	for mmi in world_root.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = mmi.multimesh
		if mm == null:
			continue
		var pos := []
		for i in mm.instance_count:
			var o: Vector3 = mmi.global_transform * mm.get_instance_transform(i).origin
			pos.append([snappedf(o.x, 0.01), snappedf(o.y, 0.01), snappedf(o.z, 0.01)])
		out.append({"name": str(mmi.name), "path": _rel(world_root, mmi), "positions": pos})
	return out


## Vehículos (RigidBody3D/VehicleBody3D) y personajes (CharacterBody3D) de toda la
## escena, estén o no registrados en SpatialOccupancy: posición, huella XZ
## (AABB mundial de sus mallas) y si el vehículo es de tráfico IA o estacionado.
func _dump_actors(main: Node) -> Array:
	var out := []
	for n in main.find_children("*", "PhysicsBody3D", true, false):
		if not (n is RigidBody3D or n is CharacterBody3D):
			continue
		# Caja en el espacio local del cuerpo (orientada) y su AABB mundial.
		var box := AABB()
		var local_box := AABB()
		var first := true
		var inv: Transform3D = n.global_transform.affine_inverse()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			var bb: AABB = mi.global_transform * mi.get_aabb()
			var lb: AABB = (inv * mi.global_transform) * mi.get_aabb()
			box = bb if first else box.merge(bb)
			local_box = lb if first else local_box.merge(lb)
			first = false
		var corners := []
		if not first:
			for cx in [local_box.position.x, local_box.end.x]:
				for cz in [local_box.position.z, local_box.end.z]:
					var w: Vector3 = n.global_transform * Vector3(cx, local_box.position.y, cz)
					corners.append([w.x, w.z])
		var p: Vector3 = n.global_position
		out.append({
			"name": str(n.name), "path": str(main.get_path_to(n)),
			"kind": "vehicle" if n is RigidBody3D else "character",
			"ai": bool(n.get("ai_enabled")) if n.get("ai_enabled") != null else false,
			"pos": [p.x, p.y, p.z], "rot_y": rad_to_deg(n.global_rotation.y),
			"aabb": [] if first else [box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z],
			"corners": corners,
		})
	return out


func _color_of(mat: Material) -> String:
	if mat is ShaderMaterial:
		var c = mat.get_shader_parameter("albedo")
		if c is Color:
			return c.to_html(false)
	elif mat is StandardMaterial3D:
		return mat.albedo_color.to_html(false)
	return "?"


func _rel(world_root: Node, n: Node) -> String:
	return str(world_root.get_path_to(n))


## Capa de suelo: triángulos horizontales (normal Y > 0.98) bajo GROUND_MAX_Y, por
## superficie y material. Volúmenes: AABB mundial y huella XZ de cada malla.
func _dump_meshes(world_root: Node3D, dump: Dictionary) -> void:
	for mi in world_root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var xf: Transform3D = mi.global_transform
		var path := _rel(world_root, mi)
		var aabb: AABB = xf * mi.get_aabb()
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(s)
			var arrays: Array = mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := idx.size() if not idx.is_empty() else verts.size()
			var tris := []
			var foot := []
			var roofs := []
			var k := 0
			while k + 2 < n:
				var a: Vector3 = xf * verts[idx[k] if not idx.is_empty() else k]
				var b: Vector3 = xf * verts[idx[k + 1] if not idx.is_empty() else k + 1]
				var c: Vector3 = xf * verts[idx[k + 2] if not idx.is_empty() else k + 2]
				k += 3
				var nrm := (b - a).cross(c - a)
				if nrm.length_squared() < 1e-10:
					continue
				nrm = nrm.normalized()
				var maxy := maxf(a.y, maxf(b.y, c.y))
				# Godot usa orden horario como cara frontal: la normal "visible" es -nrm.
				if absf(nrm.y) > 0.98 and maxy < GROUND_MAX_Y and absf(a.y - b.y) < 0.002 and absf(a.y - c.y) < 0.002:
					tris.append([snappedf(a.x, 0.01), snappedf(a.z, 0.01), snappedf(b.x, 0.01), snappedf(b.z, 0.01),
						snappedf(c.x, 0.01), snappedf(c.z, 0.01), snappedf(a.y, 0.0001), 1 if nrm.y < 0.0 else -1])
				else:
					if maxy > 0.4 and foot.size() < 3000:
						foot.append([snappedf(a.x, 0.05), snappedf(a.z, 0.05)])
					# Techos: caras horizontales visibles hacia arriba sobre 2 m (huella exacta).
					if nrm.y < -0.98 and minf(a.y, minf(b.y, c.y)) > 2.0 and roofs.size() < 40000:
						roofs.append([snappedf(a.x, 0.05), snappedf(a.z, 0.05), snappedf(b.x, 0.05), snappedf(b.z, 0.05),
							snappedf(c.x, 0.05), snappedf(c.z, 0.05), snappedf(maxy, 0.01)])
			if not tris.is_empty():
				dump.ground.append({"path": path, "surface": s, "color": _color_of(mat), "tris": tris})
			if aabb.size.y > 0.4:
				dump.volumes.append({"path": path, "surface": s, "color": _color_of(mat),
					"aabb": [aabb.position.x, aabb.position.y, aabb.position.z, aabb.end.x, aabb.end.y, aabb.end.z],
					"mesh": mi.mesh.get_class(), "foot": foot, "roofs": roofs})
