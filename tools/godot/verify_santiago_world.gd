extends SceneTree
## Verificación en tiempo de ejecución de Santiago Centro:
## - Valida que el mundo cargue desde main.tscn (sin plaza genérica).
## - Verifica manzanas vacías, calles, intersecciones, semáforos, NPCs y vehículos.
## - Simula movimiento del jugador y tráfico IA durante ~3.5 s.
## - Captura vista aérea cenital y vistas en perspectiva del jugador.

func _initialize() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)

	# Esperar varios cuadros para que _ready() y la física inicialicen.
	for i in 10:
		await process_frame

	var wm = main.world_manager
	var player := main.get_node_or_null("Player") as CharacterBody3D
	var cam: Camera3D = player._camera if player else null

	var checks := {
		"no_iglesia": main.get_node_or_null("Iglesia") == null,
		"santiago_world": main.get_node_or_null("SantiagoCentroWorld") != null,
		"player_exists": player != null,
		"road_segments": wm.road_system.segments.size(),
		"driveable_roads": wm.road_system.driveable_segments.size(),
		"intersections": wm.intersection_system.intersections.size(),
		"traffic_lights": wm.traffic_lights.clusters.size(),
		"urban_blocks": wm.urban_blocks.blocks_data.size(),
		"empty_lots_ok": _verify_empty_lots(wm.urban_blocks.district_node),
		"npcs_on_sidewalks": _count_npcs(main),
		"vehicles": main.get_tree().get_nodes_in_group("vehicles").size(),
		"player_spawn": player.global_position if player else Vector3.ZERO,
	}
	print("[verify] ", JSON.stringify(checks))

	# Registrar posiciones iniciales de NPCs y vehículos de tráfico.
	var npc_start := {}
	for c in main.get_children():
		if c.name.begins_with("Oficinista"):
			npc_start[c.name] = c.global_position
	var traf_start := {}
	for v in main.get_tree().get_nodes_in_group("vehicles"):
		if v.name.begins_with("Trafico"):
			traf_start[v.name] = v.global_position

	# Simular 3.5 s de juego (tráfico, semáforos y NPCs).
	var t_end := Time.get_ticks_msec() + 3500
	var frames := 0
	while Time.get_ticks_msec() < t_end:
		await process_frame
		frames += 1

	var npc_moved := 0
	for k in npc_start:
		var n := main.get_node_or_null(k)
		if n and (n.global_position as Vector3).distance_to(npc_start[k]) > 0.3:
			npc_moved += 1
	var traf_moved := 0
	for k in traf_start:
		var v := main.get_node_or_null(k)
		if v and (v.global_position as Vector3).distance_to(traf_start[k]) > 0.5:
			traf_moved += 1
	print("[verify] runtime: frames=%d npc_moved=%d/%d traffic_moved=%d/%d" % [
		frames, npc_moved, npc_start.size(), traf_moved, traf_start.size()
	])

	# 1. Captura perspectiva del jugador (Paseo Ahumada).
	if cam:
		cam.make_current()
		await process_frame
		await process_frame
		_save_shot("res://screenshots/stgo_player_view.png")

	# 2. Captura desde el norte (Plaza de la Constitución -> fachada norte de La Moneda).
	var north_cam := Camera3D.new()
	north_cam.far = 1500.0
	main.add_child(north_cam)
	north_cam.look_at_from_position(Vector3(-74.0, 22.0, 82.0), Vector3(-56.0, 6.0, 200.0))
	north_cam.current = true
	await process_frame
	await process_frame
	_save_shot("res://screenshots/stgo_norte.png")

	# 3. Captura desde el sur (Alameda + Bandera Bicentenario + Plaza de la Ciudadanía -> fachada sur).
	var south_cam := Camera3D.new()
	south_cam.far = 1500.0
	main.add_child(south_cam)
	south_cam.look_at_from_position(Vector3(-10.0, 42.0, 478.0), Vector3(-46.0, 12.0, 260.0))
	south_cam.current = true
	await process_frame
	await process_frame
	_save_shot("res://screenshots/stgo_sur.png")

	quit(0)


func _verify_empty_lots(district: Node3D) -> bool:
	if district == null:
		return false
	for blk in district.get_children():
		if blk.name.begins_with("blk-"):
			var lot := blk.get_node_or_null("Lot_Main")
			if lot == null or lot.get_child_count() != 0:
				return false
	return true


func _count_npcs(main: Node3D) -> int:
	var n := 0
	for c in main.get_children():
		if c.name.begins_with("Oficinista") or c.name.begins_with("Rata"):
			n += 1
	return n


func _save_shot(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(path))
	print("[verify] saved ", path)
