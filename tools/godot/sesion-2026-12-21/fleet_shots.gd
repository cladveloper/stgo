extends SceneTree
## Capturas en juego de la flota: estacionados cerca del inicio, superdeportivos
## junto a sus hitos y tráfico IA circulando (cámara siguiendo a un vehículo).

var _out := ""


func _initialize() -> void:
	_out = OS.get_environment("SHOT_DIR")
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 60 * 8:
		await physics_frame
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	cam.make_current()
	var vs := {}
	for n in main.find_children("*", "RigidBody3D", true, false):
		if n.get("ai_enabled") != null:
			vs[String(n.name)] = n
	await _shot(cam, vs, ["Sedan", "Taxi", "TaxiMediano", "CarabinerosSuv"], "flota_estacionados", Vector3(16, 11, -14))
	await _shot(cam, vs, ["LamborghiniHuracan"], "flota_lamborghini", Vector3(7, 4, 7))
	await _shot(cam, vs, ["FerrariF8"], "flota_ferrari_plaza", Vector3(-8, 5, 8))
	await _shot(cam, vs, ["AudiR8", "BusRed506", "BusRedElectrico516", "BusRedArticulado508"], "flota_alameda", Vector3(-22, 14, 18))
	for name in ["TraficoTesla", "TraficoBus507", "TraficoTucson"]:
		if vs.has(name):
			var v: Node3D = vs[name]
			for i in 30:
				var back: Vector3 = -v.global_transform.basis.z * 11.0
				cam.global_position = v.global_position + back + Vector3(0, 5, 0)
				cam.look_at(v.global_position + Vector3(0, 1, 0))
				await process_frame
			await _save("flota_trafico_" + name.trim_prefix("Trafico").to_lower())
	print("[shots] fin")
	quit(0)


func _shot(cam: Camera3D, vs: Dictionary, names: Array, file: String, offset: Vector3) -> void:
	var c := Vector3.ZERO
	var n := 0
	for k in names:
		if vs.has(k):
			c += (vs[k] as Node3D).global_position
			n += 1
	if n == 0:
		print("[shots] sin ", names)
		return
	c /= n
	cam.global_position = c + offset
	cam.look_at(c + Vector3(0, 0.6, 0))
	for i in 8:
		await process_frame
	await _save(file)


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := _out.path_join(file + ".png")
	img.save_png(path)
	print("[shots] ", path)
