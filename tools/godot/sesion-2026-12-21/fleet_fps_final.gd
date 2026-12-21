extends SceneTree
## Flota en juego: captura de estacionados, 30 s de FPS con todo el tráfico y
## seguimiento de un bus de tráfico (esquinas fuera de la calzada al doblar).

var _out := ""


func _initialize() -> void:
	_out = OS.get_environment("SHOT_DIR")
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 120:
		await physics_frame
	var wm = main.world_manager
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	cam.make_current()
	var vs := {}
	for n in main.find_children("*", "RigidBody3D", true, false):
		if n.get("ai_enabled") != null:
			vs[String(n.name)] = n
	print("[fps] vehículos: ", vs.size())

	# Estacionados: cámara sobre la calzada, detrás del primero, mirando la fila.
	for name in ["Sedan", "BusRed506", "AudiR8"]:
		if not vs.has(name):
			continue
		var v: Node3D = vs[name]
		var b: Basis = v.global_transform.basis
		cam.global_position = v.global_position - b.z * 13.0 - b.x * 4.5 + Vector3(0, 6.5, 0)
		cam.look_at(v.global_position + b.z * 12.0)
		for i in 10:
			await process_frame
		await _save("flota_estacionados_" + name.to_lower())

	# 30 s siguiendo a un bus de tráfico: FPS por segundo y esquinas de su huella.
	var bus: Node3D = vs.get("TraficoBus507", vs.get("TraficoBus516"))
	var moved := 0
	var start := {}
	for k in vs:
		start[k] = (vs[k] as Node3D).global_position
	var fps: Array = []
	var off_max := -99.0
	var t := 0.0
	var t0 := Time.get_ticks_msec()
	var next_sample := 1.0
	var frames := 0
	var next_shot := 10.0
	var yaw0 := 0.0
	var turns := 0
	if bus != null:
		yaw0 = bus.rotation.y
	var next_corner := 0.0
	while t < 75.0:
		await process_frame
		t = (Time.get_ticks_msec() - t0) / 1000.0
		if bus != null:
			var b: Basis = bus.global_transform.basis
			cam.global_position = bus.global_position - b.z * 16.0 + Vector3(0, 9.0, 0)
			cam.look_at(bus.global_position + b.z * 4.0)
			if t >= next_corner:
				next_corner = t + 0.25
				for sx in [-1.3, 1.3]:
					for sz in [-6.0, 6.0]:
						var c: Vector3 = bus.global_transform * Vector3(sx, 0, sz)
						off_max = maxf(off_max, wm.road_system.signed_distance_to_road(Vector2(c.x, c.z)))
		frames += 1
		if t >= next_sample:
			fps.append(frames / (t - next_sample + 1.0))
			frames = 0
			next_sample = t + 1.0
			if bus != null and absf(angle_difference(yaw0, bus.rotation.y)) > deg_to_rad(60.0):
				turns += 1
				print("[fps] t=%2.0f bus dobló %.0f° pos=%s esquina peor hasta ahora %.2f m" % [t, rad_to_deg(angle_difference(yaw0, bus.rotation.y)), bus.global_position.snapped(Vector3.ONE), off_max])
				yaw0 = bus.rotation.y
				await _save("flota_bus_curva_giro%d" % turns)
			if bus != null and int(t) % 5 == 0:
				print("[fps] t=%2.0f bus %s v=%.0f km/h pos=%s" % [t, bus.name, bus.speed_kmh(), bus.global_position.snapped(Vector3.ONE)])
		if t >= next_shot and bus != null:
			await _save("flota_bus_curva_%02d" % int(next_shot))
			next_shot += 25.0
	var s := 0.0
	for f in fps:
		s += f
	print("[fps] 75 s: min %.0f  prom %.0f  max %.0f  (muestras %d)" % [fps.min(), s / maxf(fps.size(), 1), fps.max(), fps.size()])
	print("[fps] bus %s: peor esquina a %.2f m del borde de la calzada (> 0 = afuera)" % [bus.name if bus else "-", off_max])
	var ai_total := 0
	for k in vs:
		if vs[k].ai_enabled:
			ai_total += 1
			if (vs[k] as Node3D).global_position.distance_to(start[k]) > 15.0:
				moved += 1
			else:
				print("[fps] quieto: ", k)
	print("[fps] tráfico IA que avanzó > 15 m en 30 s: %d de %d" % [moved, ai_total])
	print("[fps] fin")
	quit(0)


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join(file + ".png"))
	print("[fps] ", file)
