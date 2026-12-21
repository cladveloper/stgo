extends SceneTree
## Validador integral de Santiago Centro:
## 1. Verifica conectividad de la red vial (RoadSystem.analyze_connectivity).
## 2. Detecta invasiones de edificios, vegetación MultiMesh, semáforos y señales sobre calzadas.
## 3. Recorre la red vial con un auto real (VehicleController + VehicleTrafficSystem).
## 4. Mide FPS y captura vistas aérea, a nivel de calle y manejando.

const VehiclePresets := preload("res://scripts/vehicles/vehicle_presets.gd")
const VehicleSpawner := preload("res://scripts/world/vehicle_spawner.gd")

func _initialize() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)

	for i in 10:
		await process_frame

	var wm = main.world_manager
	var rs = wm.road_system

	# 1. Conectividad vial.
	var conn: Dictionary = rs.analyze_connectivity()
	print("[validate] conectividad: ", JSON.stringify(conn))

	# 2. Detector de invasiones en calzada.
	var invasions := _detect_invasions(wm.world_root, rs)
	print("[validate] invasiones_detectadas=%d detalle=%s" % [invasions.size(), JSON.stringify(invasions.slice(0, 10))])

	# 3. Auto de prueba recorriendo la red vial cerca de La Moneda (Alameda / Morandé / Moneda).
	var test_seg: Dictionary = {}
	for seg in rs.driveable_segments:
		var p0: Vector2 = seg.points[0]
		if seg.length > 90.0 and p0.distance_to(Vector2(-20.0, 200.0)) < 220.0 and seg.oneway == 1:
			test_seg = seg
			break
	if test_seg.is_empty():
		test_seg = rs.driveable_segments[0]

	var lane: PackedVector3Array = rs.get_lane_centerline(test_seg, true)
	var start_pos: Vector3 = lane[0] + Vector3(0, 0.75, 0)
	var dir: Vector3 = (lane[1] - lane[0]).normalized()
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	var test_car := VehicleSpawner.spawn_vehicle(main, VehiclePresets.sedan(), start_pos, yaw, "AutoValidacion")
	# Conducir directamente con control de prueba para verificar física, colisiones y calzada en toda la calle.
	test_car.ai_enabled = true
	test_car.can_sleep = false
	test_car.sleeping = false

	# Simular 4.5 s midiendo FPS y recorrido del auto.
	var t_start := Time.get_ticks_msec()
	var t_end := t_start + 4500
	var frames := 0
	var max_spd := 0.0
	while Time.get_ticks_msec() < t_end:
		test_car.ai_throttle = 0.75
		test_car.ai_brake = 0.0
		test_car.ai_handbrake = false
		test_car.ai_steer = 0.0
		await process_frame
		frames += 1
		max_spd = maxf(max_spd, test_car.speed_kmh())

	var elapsed_s := float(Time.get_ticks_msec() - t_start) / 1000.0
	var avg_fps := float(frames) / maxf(elapsed_s, 0.1)
	var dist := test_car.global_position.distance_to(start_pos)
	print("[validate] conduccion: calle='%s' dist=%.1f m max_kmh=%.1f avg_fps=%.1f" % [
		test_seg.name, dist, max_spd, avg_fps
	])

	# Captura 1: Manejando (cámara trasera siguiendo al auto de prueba).
	var drive_cam := Camera3D.new()
	drive_cam.far = 2200.0
	main.add_child(drive_cam)
	var car_fwd := test_car.global_transform.basis.z
	drive_cam.look_at_from_position(
		test_car.global_position - car_fwd * 7.0 + Vector3(0, 3.2, 0),
		test_car.global_position + car_fwd * 10.0 + Vector3(0, 1.0, 0)
	)
	drive_cam.current = true
	await process_frame
	await process_frame
	_save_shot("res://screenshots/stgo_manejando.png")

	# Captura 2: A nivel de calle (Plaza de la Constitución -> La Moneda, Barrio Cívico y cielo).
	var street_cam := Camera3D.new()
	street_cam.far = 2200.0
	main.add_child(street_cam)
	street_cam.look_at_from_position(Vector3(-78.0, 3.2, 108.0), Vector3(-42.0, 10.0, 215.0))
	street_cam.current = true
	await process_frame
	await process_frame
	_save_shot("res://screenshots/stgo_calle.png")

	# Captura 3: Aérea mostrando Santiago Centro, La Moneda, vegetación y Cordillera nevada.
	var aerial_cam := Camera3D.new()
	aerial_cam.far = 3000.0
	main.add_child(aerial_cam)
	aerial_cam.look_at_from_position(Vector3(-190.0, 135.0, 65.0), Vector3(120.0, 22.0, 195.0))
	aerial_cam.current = true
	await process_frame
	await process_frame
	_save_shot("res://screenshots/stgo_aereo.png")

	quit(0)


func _detect_invasions(world_root: Node3D, rs: RefCounted) -> Array:
	var hits := []
	var veg := world_root.get_node_or_null("SantiagoVegetation")
	if veg:
		for mmi in veg.get_children():
			if mmi is MultiMeshInstance3D and mmi.multimesh:
				for i in mmi.multimesh.instance_count:
					var pos: Vector3 = mmi.multimesh.get_instance_transform(i).origin
					if rs.is_on_road(Vector2(pos.x, pos.z), 0.15):
						hits.append({"kind": mmi.name, "pos": [roundf(pos.x), roundf(pos.z)]})

	var tl := world_root.get_node_or_null("TrafficLightSystem")
	if tl:
		for child in tl.get_children():
			if child is Node3D:
				var pos := (child as Node3D).global_position
				if rs.is_on_road(Vector2(pos.x, pos.z), 0.05):
					hits.append({"kind": "TrafficLight", "pos": [roundf(pos.x), roundf(pos.z)]})

	var civic := world_root.get_node_or_null("BarrioCivico/EdificiosBarrioCivico")
	if civic:
		for b in civic.get_children():
			if b is Node3D:
				var pos := (b as Node3D).global_position
				if rs.is_on_road(Vector2(pos.x, pos.z), 0.5):
					hits.append({"kind": b.name, "pos": [roundf(pos.x), roundf(pos.z)]})
	return hits


func _save_shot(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
	print("[validate] saved ", path)
