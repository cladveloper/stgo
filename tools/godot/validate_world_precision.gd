extends SceneTree
## Validador estricto de precisión espacial de Santiago Centro:
## 1. Conectividad vial (1 sola componente conexa).
## 2. Cero superposiciones entre objetos (círculos de SpatialOccupancy).
## 3. Cero colisiones entre volúmenes (cajas orientadas de edificios/plazas entre sí
##    y contra objetos puntuales).
## 4. Cero invasiones en calzada (vegetación, semáforos, letreros, paraderos,
##    edificios y volúmenes registrados).
## 5. Cero solapes de planos coplanares (z-fighting) en el Barrio Cívico y en los
##    edificios del eje Alameda.
## 6. Orientación de TODOS los letreros de calle y flechas.
## 7. Prueba de manejo por Alameda, Morandé y Teatinos con medición de FPS.
## 8. Capturas de inspección (screenshots/v3_*.png).
## Uso: tools/qa/world_precision.sh [--shots-only] [--no-shots] [--only=<prefijo de captura>]
## Termina con "[precision] RESULTADO: OK|FALLA" y "[precision] fin".

const VehiclePresets := preload("res://scripts/vehicles/vehicle_presets.gd")
const VehicleSpawner := preload("res://scripts/world/vehicle_spawner.gd")

## Subárboles auditados por z-fighting (rutas bajo SantiagoCentroWorld). Se
## revisan las BoxMesh y las cajas del kit de edificios (meta "bk_boxes").
const ZFIGHT_ROOTS := ["BarrioCivico", "PalacioLaMoneda", "UniversidadDeChile", "TorreEntel", "PlazaDeArmas"]
## Celda de la grilla espacial para emparejar cajas (m).
const ZF_CELL := 12.0
## Capturas: nombre, posición de cámara, punto mirado.
const SHOTS := [
	["v3_moneda_norte", Vector3(-80.0, 14.0, 92.0), Vector3(-52.0, 8.0, 182.0)],
	["v3_moneda_norte_peatonal", Vector3(-58.0, 1.7, 150.0), Vector3(-51.0, 7.0, 182.0)],
	["v3_moneda_sur", Vector3(-30.0, 16.0, 398.0), Vector3(-48.0, 6.0, 292.0)],
	["v3_moneda_sur_peatonal", Vector3(-62.0, 1.7, 330.0), Vector3(-50.0, 6.0, 292.0)],
	["v3_moneda_este_morande", Vector3(14.0, 3.0, 268.0), Vector3(-4.0, 7.0, 220.0)],
	["v3_moneda_oeste_teatinos", Vector3(-118.0, 3.0, 268.0), Vector3(-100.0, 7.0, 220.0)],
	["v3_alameda_bancoestado", Vector3(-95.0, 12.0, 448.0), Vector3(60.0, 14.0, 360.0)],
	["v3_alameda_poniente", Vector3(40.0, 12.0, 410.0), Vector3(-200.0, 20.0, 450.0)],
	["v3_ministerios_norte", Vector3(-60.0, 20.0, 200.0), Vector3(-70.0, 14.0, 70.0)],
	["v3_aerea_barrio_civico", Vector3(-40.0, 300.0, 470.0), Vector3(-45.0, 0.0, 230.0)],
	["v3_cenital_barrio_civico", Vector3(-45.0, 420.0, 241.0), Vector3(-45.0, 0.0, 240.0)],
	["v3_manejo_alameda", Vector3(-160.0, 2.2, 437.0), Vector3(0.0, 2.0, 398.0)],
	["v3_manejo_morande", Vector3(24.0, 2.2, 360.0), Vector3(4.0, 2.0, 200.0)],
	["v3_teatro_nacional", Vector3(14.0, 3.0, 300.0), Vector3(33.0, 5.0, 312.0)],
	["v4_plaza_armas_catedral", Vector3(240.0, 1.7, -322.0), Vector3(180.0, 12.0, -335.0)],
	["v4_plaza_armas_frente_norte", Vector3(250.0, 2.0, -300.0), Vector3(245.0, 12.0, -400.0)],
	["v4_plaza_armas_portal_odeon", Vector3(270.0, 6.0, -360.0), Vector3(285.0, 8.0, -240.0)],
	["v4_plaza_armas_aerea", Vector3(260.0, 230.0, -140.0), Vector3(258.0, 0.0, -320.0)],
	["v4_arboleda_norte", Vector3(250.0, 1.7, -312.0), Vector3(245.0, 6.0, -360.0)],
	["v4_arboleda_sur", Vector3(262.0, 1.7, -328.0), Vector3(268.0, 6.0, -270.0)],
	["v4_arboleda_este", Vector3(250.0, 1.7, -322.0), Vector3(320.0, 6.0, -330.0)],
	["v4_arboleda_oeste", Vector3(264.0, 1.7, -318.0), Vector3(190.0, 8.0, -330.0)],
	["v4_uchile_alameda", Vector3(170.0, 8.0, 370.0), Vector3(214.0, 10.0, 425.0)],
	["v4_torre_entel", Vector3(-200.0, 20.0, 380.0), Vector3(-258.0, 50.0, 438.0)],
	# A altura de persona (1,7 m): fachada de la Catedral y su vecino el Sagrario;
	# Plaza de la Constitución (círculo, senderos y prados) hacia La Moneda.
	["v5_catedral_frente", Vector3(212.0, 1.7, -346.0), Vector3(184.0, 14.0, -344.0)],
	["v5_catedral_diagonal", Vector3(222.0, 1.7, -300.0), Vector3(184.0, 16.0, -340.0)],
	["v5_catedral_norte", Vector3(200.0, 1.7, -378.0), Vector3(184.0, 14.0, -330.0)],
	["v5_constitucion_norte", Vector3(-62.0, 1.7, 88.0), Vector3(-54.0, 4.0, 160.0)],
	["v5_constitucion_circulo", Vector3(-82.0, 1.7, 114.0), Vector3(-60.0, 2.0, 96.0)],
	["v5_constitucion_sur", Vector3(-40.0, 1.7, 172.0), Vector3(-60.0, 3.0, 100.0)],
]

var _shots_only := false
var _no_shots := false
var _only := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--shots-only":
			_shots_only = true
		elif a == "--no-shots":
			_no_shots = true
		elif a.begins_with("--only="):
			# Solo las capturas cuyo nombre empieza con el prefijo (implica --shots-only).
			_only = a.trim_prefix("--only=")
			_shots_only = true

	var main_scene := load("res://main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)

	for i in 10:
		await process_frame

	var wm = main.world_manager
	var rs = wm.road_system
	var occ = wm.occupancy
	var fails := []

	if not _shots_only:
		# 1. Conectividad.
		var conn: Dictionary = rs.analyze_connectivity()
		print("[precision] conectividad: ", JSON.stringify(conn))
		if int(conn.get("components", 0)) != 1:
			fails.append("conectividad")

		# 2. Superposiciones objeto-objeto (círculos).
		var overlaps: Array = occ.find_overlaps(0.05)
		print("[precision] superposiciones_objetos=%d detalle=%s" % [overlaps.size(), JSON.stringify(overlaps.slice(0, 10))])
		if not overlaps.is_empty():
			fails.append("superposiciones_objetos")

		# 3. Colisiones entre volúmenes (cajas) y cajas contra objetos puntuales.
		var box_hits: Array = occ.find_box_overlaps(0.05)
		box_hits.append_array(occ.find_polygon_overlaps(0.5))
		# Voladizos de fachada (cornisas, balcones: envolvente = huella + 0,65 m,
		# 0 en medianeras) dentro de otra huella: franja ≤ 0,9 m, informativo.
		# Un solape de VOLUMEN (huella contra huella, incluidos hitos circulares
		# como la Torre Entel) sí falla, en colisiones_volumenes.
		var env_hits: Array = occ.find_envelope_overlaps(0.5)
		env_hits.sort_custom(func(x, y): return float(x.area) > float(y.area))
		print("[precision] voladizos_sobre_vecino=%d (informativo) detalle=%s" % [env_hits.size(), JSON.stringify(env_hits.slice(0, 5))])
		# Cornisa contra cornisa (envolvente contra envolvente, como el raster de
		# techos de la auditoría): dos vuelos que se cruzan en el aire.
		var cc := _cornice_pairs(occ, 1.0)
		print("[precision] cornisa_contra_cornisa=%d (informativo) detalle=%s" % [cc.size(), JSON.stringify(cc.slice(0, 12))])
		print("[precision] colisiones_volumenes=%d detalle=%s" % [box_hits.size(), JSON.stringify(box_hits.slice(0, 10))])
		if not box_hits.is_empty():
			fails.append("colisiones_volumenes")
		var circ_box: Array = occ.find_circle_box_overlaps(0.05)
		print("[precision] objetos_dentro_de_volumenes=%d detalle=%s" % [circ_box.size(), JSON.stringify(circ_box.slice(0, 10))])
		if not circ_box.is_empty():
			fails.append("objetos_dentro_de_volumenes")

		# 4. Invasiones en calzada (objetos sueltos y volúmenes registrados).
		var road_hits := _detect_road_invasions(wm.world_root, rs)
		road_hits.append_array(_detect_box_road_invasions(occ, rs))
		road_hits.append_array(_detect_polygon_road_invasions(occ, rs))
		road_hits.append_array(_detect_envelope_road_invasions(occ, rs))
		road_hits.append_array(_detect_ground_actor_invasions(wm.world_root, rs))
		print("[precision] invasiones_calzada=%d detalle=%s" % [road_hits.size(), JSON.stringify(road_hits.slice(0, 10))])
		if not road_hits.is_empty():
			fails.append("invasiones_calzada")

		# 5. Z-fighting entre planos coplanares.
		var zf := _detect_zfighting(wm.world_root)
		var zf_by := {}
		for z in zf:
			zf_by[z.root] = int(zf_by.get(z.root, 0)) + 1
		print("[precision] zfighting=%d por_zona=%s detalle=%s" % [zf.size(), JSON.stringify(zf_by), JSON.stringify(zf.slice(0, 10))])
		if not zf.is_empty():
			fails.append("zfighting")

		# 6. Orientación de letreros y sentidos de calle.
		var bad_signs := 0
		for s in wm.street_signs.placed_signs_meta:
			var ry: float = s.rot_y
			var flow: Vector2 = s.flow
			var plate_x := Vector2(cos(ry), -sin(ry))
			if plate_x.dot(flow) < 0.99:
				bad_signs += 1
		print("[precision] letreros_totales=%d mal_orientados=%d" % [wm.street_signs.placed_signs_meta.size(), bad_signs])
		if bad_signs > 0:
			fails.append("letreros")

		# 7. Manejo por Alameda, Morandé y Teatinos.
		var min_fps := 1e9
		for street in ["Avenida Libertador Bernardo O'Higgins", "Morandé", "Teatinos"]:
			var r := await _drive_test(main, rs, street)
			print("[precision] manejo: %s" % JSON.stringify(r))
			if r.is_empty() or float(r.dist) < 10.0:
				fails.append("manejo_" + street)
			if not r.is_empty():
				min_fps = minf(min_fps, float(r.avg_fps))
		print("[precision] fps_min_manejo=%.1f" % min_fps)
		if min_fps < 55.0:
			fails.append("fps")

	if not _shots_only:
		# Arboleda de Plaza de Armas: conteo de vegetación y FPS a altura de persona.
		print("[precision] vegetacion=%s" % JSON.stringify(wm.vegetation_system.counts))
		var gcam := Camera3D.new()
		gcam.far = 3200.0
		main.add_child(gcam)
		gcam.current = true
		var t0 := Time.get_ticks_msec()
		var frames := 0
		while Time.get_ticks_msec() < t0 + 3000:
			var ang := float(Time.get_ticks_msec() - t0) / 3000.0 * TAU
			gcam.look_at_from_position(Vector3(257.0, 1.7, -320.0) + Vector3(cos(ang), 0, sin(ang)) * 8.0, Vector3(257.0, 4.0, -320.0) + Vector3(cos(ang), 0, sin(ang)) * 40.0)
			await process_frame
			frames += 1
		var grove_fps := float(frames) / (float(Time.get_ticks_msec() - t0) / 1000.0)
		print("[precision] fps_arboleda=%.1f" % grove_fps)
		if grove_fps < 55.0:
			fails.append("fps_arboleda")
		gcam.queue_free()

	if not _no_shots:
		var cam := Camera3D.new()
		cam.far = 3200.0
		main.add_child(cam)
		cam.current = true
		for s in SHOTS:
			if not String(s[0]).begins_with(_only):
				continue
			cam.look_at_from_position(s[1], s[2])
			await _wait2()
			_save("res://screenshots/%s.png" % s[0])

	if _shots_only:
		print("[precision] RESULTADO: OK (solo capturas)")
	elif fails.is_empty():
		print("[precision] RESULTADO: OK")
	else:
		print("[precision] RESULTADO: FALLA %s" % JSON.stringify(fails))
	print("[precision] fin")
	quit(0 if fails.is_empty() else 1)


func _drive_test(main: Node, rs: RefCounted, street: String) -> Dictionary:
	var segs: Array = rs.by_name.get(street, [])
	var test_seg: Dictionary = {}
	for seg in segs:
		if not seg.is_driveable:
			continue
		var p0: Vector2 = seg.points[0]
		if seg.length > 60.0 and p0.distance_to(Vector2(-50.0, 250.0)) < 260.0:
			if test_seg.is_empty() or float(seg.length) > float(test_seg.length):
				test_seg = seg
	if test_seg.is_empty():
		return {}
	var lane: PackedVector3Array = rs.get_lane_centerline(test_seg, true)
	# Partir en un punto del carril sin otros vehículos (tráfico o estacionados)
	# en 9 m a la redonda, con 40 m de carril por delante.
	var start_pos: Vector3 = lane[0] + Vector3(0, 0.75, 0)
	var dir: Vector3 = (lane[1] - lane[0]).normalized()
	var found := false
	for i in lane.size() - 1:
		var a: Vector3 = lane[i]
		var b: Vector3 = lane[i + 1]
		var seg_len := a.distance_to(b)
		var t := 0.0
		while t < seg_len and not found:
			var p := a.lerp(b, t / seg_len)
			if _lane_ahead(lane, i, t) > 40.0 and _vehicles_near(main, p, 9.0) == 0:
				start_pos = p + Vector3(0, 0.75, 0)
				dir = (b - a).normalized()
				found = true
			t += 6.0
		if found:
			break
	var car := VehicleSpawner.spawn_vehicle(main, VehiclePresets.sedan(), start_pos, rad_to_deg(atan2(dir.x, dir.z)), "AutoPrecision")
	car.ai_enabled = true
	car.can_sleep = false
	car.sleeping = false
	var t0 := Time.get_ticks_msec()
	var frames := 0
	var max_spd := 0.0
	while Time.get_ticks_msec() < t0 + 3000:
		car.ai_throttle = 0.7
		car.ai_brake = 0.0
		car.ai_handbrake = false
		await process_frame
		frames += 1
		max_spd = maxf(max_spd, car.speed_kmh())
	var avg_fps := float(frames) / maxf(float(Time.get_ticks_msec() - t0) / 1000.0, 0.1)
	var res := {
		"calle": street,
		"tramo": test_seg.id,
		"dist": snappedf(car.global_position.distance_to(start_pos), 0.1),
		"max_kmh": snappedf(max_spd, 0.1),
		"avg_fps": snappedf(avg_fps, 0.1),
		"inicio": [snappedf(start_pos.x, 0.1), snappedf(start_pos.z, 0.1)],
	}
	car.queue_free()
	await process_frame
	return res


func _lane_ahead(lane: PackedVector3Array, i: int, t: float) -> float:
	var d := lane[i].distance_to(lane[i + 1]) - t
	for k in range(i + 1, lane.size() - 1):
		d += lane[k].distance_to(lane[k + 1])
	return d


func _vehicles_near(main: Node, p: Vector3, r: float) -> int:
	var n := 0
	for c in main.get_children():
		if c is RigidBody3D and (c as Node3D).global_position.distance_to(p) < r:
			n += 1
	return n


func _wait2() -> void:
	for i in 3:
		await process_frame


func _detect_road_invasions(world_root: Node3D, rs: RefCounted) -> Array:
	var hits := []
	var veg := world_root.get_node_or_null("SantiagoVegetation")
	if veg:
		for mmi in veg.get_children():
			if mmi is MultiMeshInstance3D and mmi.multimesh:
				for i in mmi.multimesh.instance_count:
					var pos: Vector3 = mmi.multimesh.get_instance_transform(i).origin
					if rs.is_on_road(Vector2(pos.x, pos.z), 0.15):
						hits.append({"kind": mmi.name, "pos": [roundf(pos.x), roundf(pos.z)]})
	for node_path in ["TrafficLightSystem", "SantiagoUrbanDetails/StreetNameSigns", "SantiagoUrbanDetails/RedBusStops"]:
		var grp := world_root.get_node_or_null(node_path)
		if grp:
			for c in grp.get_children():
				if c is Node3D:
					var pos := (c as Node3D).global_position
					if rs.is_on_road(Vector2(pos.x, pos.z), 0.1):
						hits.append({"kind": node_path, "pos": [roundf(pos.x), roundf(pos.z)]})
	return hits


## Muestrea el perímetro y el interior de cada caja registrada (edificios, plazas,
## espejos de agua) y reporta los puntos que caen sobre una calzada vehicular.
func _detect_box_road_invasions(occ: RefCounted, rs: RefCounted) -> Array:
	var hits := []
	for b in occ.boxes:
		# Autos estacionados junto a la solera (vehicle_spawner): van en la
		# calzada por diseño; su control es de la sesión de vehículos.
		if str(b.kind) == "vehicle":
			continue
		var h: Vector2 = b.half
		var c: Vector2 = b.center
		var nx := maxi(2, int(ceil(h.x * 2.0 / 2.0)))
		var nz := maxi(2, int(ceil(h.y * 2.0 / 2.0)))
		var found := false
		for ix in nx + 1:
			for iz in nz + 1:
				var lx := -h.x + h.x * 2.0 * float(ix) / float(nx)
				var lz := -h.y + h.y * 2.0 * float(iz) / float(nz)
				var p: Vector2 = occ.box_local_to_world(b, Vector2(lx, lz))
				if rs.is_on_road(p, 0.0):
					hits.append({"kind": b.kind, "pos": [snappedf(p.x, 0.1), snappedf(p.y, 0.1)], "dist": snappedf(rs.signed_distance_to_road(p), 0.01)})
					found = true
					break
			if found:
				break
	return hits


## Huellas poligonales: muestrea el borde (cada 1 m, 0,1 m hacia adentro) y el
## interior (grilla de 2 m) y reporta la primera muestra sobre calzada.
func _detect_polygon_road_invasions(occ: RefCounted, rs: RefCounted) -> Array:
	var hits := []
	for pg in occ.polygons:
		var poly: PackedVector2Array = pg.poly
		var samples := PackedVector2Array()
		var n := poly.size()
		var c := Vector2.ZERO
		for p in poly:
			c += p
		c /= float(n)
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			var k := maxi(1, int(a.distance_to(b)))
			for t in k + 1:
				var q := a.lerp(b, float(t) / float(k))
				samples.append(q + (c - q).normalized() * 0.1)
		var r: Rect2 = pg.rect
		var x := r.position.x
		while x < r.end.x:
			var z := r.position.y
			while z < r.end.y:
				if Geometry2D.is_point_in_polygon(Vector2(x, z), poly):
					samples.append(Vector2(x, z))
				z += 2.0
			x += 2.0
		for q in samples:
			if rs.is_on_road(q, 0.0):
				hits.append({"kind": pg.kind, "pos": [snappedf(q.x, 0.1), snappedf(q.y, 0.1)], "dist": snappedf(rs.signed_distance_to_road(q), 0.01)})
				break
	return hits


## Voladizos sobre calzada: muestrea el borde de cada envolvente cada 1 m.
func _detect_envelope_road_invasions(occ: RefCounted, rs: RefCounted) -> Array:
	var hits := []
	for pg in occ.polygons:
		var env: PackedVector2Array = pg.get("envelope", PackedVector2Array())
		var n := env.size()
		var found := false
		for i in n:
			var a := env[i]
			var b := env[(i + 1) % n]
			var k := maxi(1, int(a.distance_to(b)))
			for t in k + 1:
				var q := a.lerp(b, float(t) / float(k))
				if rs.is_on_road(q, 0.0):
					hits.append({"kind": "voladizo:" + str(pg.kind), "pos": [snappedf(q.x, 0.1), snappedf(q.y, 0.1)], "dist": snappedf(rs.signed_distance_to_road(q), 0.01)})
					found = true
					break
			if found:
				break
	return hits


## Personajes y objetos sueltos marcados con la meta "ground_check" (radio):
## guardias, estatuas, mástiles, faroles y bancas de las plazas.
func _detect_ground_actor_invasions(world_root: Node3D, rs: RefCounted) -> Array:
	var hits := []
	for n in world_root.find_children("*", "Node3D", true, false):
		if not n.has_meta("ground_check"):
			continue
		var pos := (n as Node3D).global_position
		if rs.is_on_road(Vector2(pos.x, pos.z), float(n.get_meta("ground_check"))):
			hits.append({"kind": str(n.name), "pos": [snappedf(pos.x, 0.1), snappedf(pos.z, 0.1)]})
	return hits


## Busca pares de caras coplanares superpuestas con la misma orientación entre
## cajas (BoxMesh y cajas del kit de edificios), usando una grilla espacial.
func _detect_zfighting(world_root: Node3D) -> Array:
	var out := []
	var boxes := []
	for path in ZFIGHT_ROOTS:
		var r := world_root.get_node_or_null(path)
		if r == null:
			continue
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			if not mi.visible:
				continue
			var gx: Transform3D = mi.global_transform
			if mi.mesh is BoxMesh:
				boxes.append({"xf": gx, "size": (mi.mesh as BoxMesh).size, "name": str(mi.name), "root": path})
			if mi.has_meta("bk_boxes"):
				for bb in mi.get_meta("bk_boxes"):
					boxes.append({"xf": gx * (bb[0] as Transform3D), "size": bb[1], "name": str(mi.name), "root": path,
						"no_back": bb.size() > 3 and bool(bb[3])})
	# Grilla: cada caja entra en todas las celdas que toca su AABB en XZ.
	var grid := {}
	for i in boxes.size():
		var b: Dictionary = boxes[i]
		var aabb: AABB = (b.xf as Transform3D) * AABB(-(b.size as Vector3) * 0.5, b.size)
		b["aabb"] = aabb
		b["basis"] = (b.xf as Transform3D).basis.orthonormalized()
		for cx in range(int(floor(aabb.position.x / ZF_CELL)), int(floor(aabb.end.x / ZF_CELL)) + 1):
			for cz in range(int(floor(aabb.position.z / ZF_CELL)), int(floor(aabb.end.z / ZF_CELL)) + 1):
				var key := Vector2i(cx, cz)
				if not grid.has(key):
					grid[key] = []
				grid[key].append(i)
	var seen := {}
	for key in grid:
		var ids: Array = grid[key]
		for ii in ids.size():
			var i: int = ids[ii]
			var a: Dictionary = boxes[i]
			for jj in range(ii + 1, ids.size()):
				var j: int = ids[jj]
				var pk := Vector2i(mini(i, j), maxi(i, j))
				if seen.has(pk):
					continue
				var b: Dictionary = boxes[j]
				if not (a.aabb as AABB).grow(0.01).intersects(b.aabb):
					continue
				seen[pk] = true
				var hit := _coplanar(a, b)
				if not hit.is_empty():
					out.append(hit)
	return out


func _coplanar(a: Dictionary, b: Dictionary) -> Dictionary:
	var abas: Basis = a.basis
	var bbas: Basis = b.basis
	# Misma orientación (ejes paralelos, posiblemente permutados en signo).
	if not abas.is_equal_approx(bbas):
		return {}
	var inv: Transform3D = (a.xf as Transform3D).affine_inverse()
	var bc: Vector3 = inv * (b.xf as Transform3D).origin
	var ah: Vector3 = (a.size as Vector3) * 0.5
	var bh: Vector3 = (b.size as Vector3) * 0.5
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			if axis == 1 and sgn < 0.0:
				continue  # caras inferiores: apoyadas, no se ven
			if axis == 2 and sgn < 0.0 and (bool(a.get("no_back", false)) or bool(b.get("no_back", false))):
				continue  # cara trasera omitida (pegada al muro)
			var fa: float = sgn * ah[axis]
			var fb: float = bc[axis] + sgn * bh[axis]
			if absf(fa - fb) > 0.003:
				continue
			var area := 1.0
			for k in 3:
				if k == axis:
					continue
				var lo := maxf(-ah[k], bc[k] - bh[k])
				var hi := minf(ah[k], bc[k] + bh[k])
				area *= maxf(0.0, hi - lo)
			if area > 0.02:
				var o: Vector3 = (b.xf as Transform3D).origin
				return {"root": a.root, "a": a.name, "b": b.name, "eje": "xyz"[axis], "area": snappedf(area, 0.01), "pos": [roundf(o.x), snappedf(o.y, 0.01), roundf(o.z)]}
	return {}


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
	print("[precision] saved ", path)


## Pares de polígonos registrados cuyas envolventes (huella + vuelo de fachada)
## se cruzan en más de `min_area` m² fuera de ambas huellas. Mayor área primero.
func _cornice_pairs(occ: RefCounted, min_area: float) -> Array:
	var out := []
	var pgs: Array = occ.polygons
	for i in pgs.size():
		var a: Dictionary = pgs[i]
		var ea: PackedVector2Array = a.get("envelope", PackedVector2Array())
		if ea.size() < 3:
			continue
		for j in range(i + 1, pgs.size()):
			var b: Dictionary = pgs[j]
			var eb: PackedVector2Array = b.get("envelope", PackedVector2Array())
			if eb.size() < 3 or not (a.rect as Rect2).grow(1.5).intersects((b.rect as Rect2).grow(1.5)):
				continue
			var area := 0.0
			var c := Vector2.ZERO
			for part in Geometry2D.intersect_polygons(ea, eb):
				# Solo lo que queda en el aire (fuera de las dos huellas).
				for p1 in Geometry2D.clip_polygons(part, a.poly):
					for p2 in Geometry2D.clip_polygons(p1, b.poly):
						var ar := absf(_poly_area(p2))
						area += ar
						if ar > 0.0:
							c = p2[0]
			if area > min_area:
				out.append({"a": a.kind, "b": b.kind, "area": snappedf(area, 0.1), "pos": [roundf(c.x), roundf(c.y)]})
	out.sort_custom(func(x, y): return float(x.area) > float(y.area))
	return out


func _poly_area(p: PackedVector2Array) -> float:
	var s := 0.0
	for k in p.size():
		var q0 := p[k]
		var q1 := p[(k + 1) % p.size()]
		s += q0.x * q1.y - q1.x * q0.y
	return s * 0.5
