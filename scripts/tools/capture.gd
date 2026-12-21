extends Node
## Modo captura: recorre tomas fijas, mide FPS (sin vsync) y guarda
## screenshots en res://screenshots/, luego cierra el juego.
## Se activa con:  Godot --path . -- --capture=<etiqueta>

const SHOTS := [
	{"name": "plaza", "pos": Vector3(16, 6, 44), "target": Vector3(0, 8, -4)},
	{"name": "personaje", "pos": Vector3(1.4, 1.7, 23.2), "target": Vector3(0, 1.3, 26)},
	{"name": "lateral", "pos": Vector3(-26, 7, -36), "target": Vector3(0, 6, -12)},
]
const WARMUP_FRAMES := 90
const MEASURE_FRAMES := 300

var tag := "capture"
var lighting_name := ""


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	# Siempre encima: si otra ventana la tapa, macOS deja de dibujarla y las
	# pruebas que esperan un cuadro (capturas) se quedan pegadas.
	get_window().always_on_top = true
	_run.call_deferred()


func _run() -> void:
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)

	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var lines := PackedStringArray()
	lines.append("captura: %s | iluminación: %s | GPU: %s | %s" % [
		tag, lighting_name, RenderingServer.get_video_adapter_name(),
		Time.get_datetime_string_from_system()])

	var vp_rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var total := 0.0
	for shot in SHOTS:
		cam.look_at_from_position(shot.pos, shot.target)
		cam.make_current()
		for i in WARMUP_FRAMES:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var cpu_ms := 0.0
		var gpu_ms := 0.0
		for i in MEASURE_FRAMES:
			await get_tree().process_frame
			cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(vp_rid)
			gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var secs := (Time.get_ticks_usec() - t0) / 1000000.0
		var fps := MEASURE_FRAMES / secs
		total += fps
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("%s_%s.png" % [tag, shot.name]))
		lines.append("%-10s %7.1f fps  (%.2f ms/frame · render CPU %.2f ms · GPU %.2f ms · %d draw calls)" % [
				shot.name, fps, 1000.0 / fps, cpu_ms / MEASURE_FRAMES, gpu_ms / MEASURE_FRAMES, draws])
	lines.append("%-10s %7.1f fps" % ["promedio", total / SHOTS.size()])
	lines.append_array(await _animation_test(cam, dir))

	var report := "\n".join(lines)
	print(report)
	var f := FileAccess.open(dir.path_join("%s_fps.txt" % tag), FileAccess.WRITE)
	f.store_string(report + "\n")
	f.close()
	get_tree().quit()


## Prueba de gameplay en el juego real: conduce al jugador con inputs simulados,
## verifica cada comportamiento (PASS/FAIL) y arma una hoja de cuadros
## (<tag>_anim.png) con los momentos clave.
var _player: Node
var _cam: Camera3D
var _frames := []
var _results := PackedStringArray()
var _dir := ""


func _animation_test(cam: Camera3D, dir: String) -> PackedStringArray:
	_player = get_parent().get_node_or_null("Player")
	_dir = dir
	if _player == null:
		return PackedStringArray()
	_cam = cam
	cam.make_current()
	# --tests=vehicles corre solo las pruebas de vehículos (iteración rápida).
	var only_vehicles := OS.get_cmdline_user_args().has("--tests=vehicles")
	if not only_vehicles:
		await _movement_tests()
		if _player.has_method("get_combat"):
			await _combat_tests()
		if _player.has_method("get_movement_snapshot"):
			await _free_movement_tests()
		if _player.has_method("switch_character"):
			await _character_tests()
	if get_parent().has_node("VehicleInteraction"):
		await _vehicle_tests()

	var cols := 4
	var rows := ceili(_frames.size() / float(cols))
	var sheet := Image.create(320 * cols, 320 * rows, false, Image.FORMAT_RGBA8)
	for i in _frames.size():
		sheet.blit_rect(_frames[i], Rect2i(0, 0, 320, 320), Vector2i((i % cols) * 320, (i / cols) * 320))
	sheet.save_png(dir.path_join("%s_anim.png" % tag))
	var passed := 0
	for r in _results:
		passed += 1 if r.begins_with("PASS") else 0
	_results.append("gameplay: %d/%d PASS" % [passed, _results.size()])
	return _results


func _movement_tests() -> void:
	var p := _player
	_reset_player(Vector3(0, 0.1, 26), PI)
	await _wait(0.6)
	_check(p._animator.state == "idle", "idle en reposo", p._animator.state)

	# 1. Caminar.
	var start: Vector3 = p.global_position
	Input.action_press("move_forward")
	await _wait(1.0)
	await _snap("walk")
	_check(p.global_position.distance_to(start) > 2.5 and p._animator.state == "walk",
			"1 caminar mueve al jugador", "%.1f m, %s" % [p.global_position.distance_to(start), p._animator.state])
	# 2. Correr: estado run y más velocidad.
	Input.action_press("run")
	await _wait(0.9)
	await _snap("run")
	_check(p._animator.state == "run" and _hspeed() > p.walk_speed + 2.0,
			"2 correr cambia postura y velocidad", "%s %.1f m/s" % [p._animator.state, _hspeed()])
	Input.action_release("run")
	Input.action_release("move_forward")
	await _wait(0.8)

	# 3-6. Salto, doble salto con mortal, tercer salto bloqueado, reinicio al aterrizar.
	await _tap("jump")
	await _wait(0.12)
	_check(p.velocity.y > 2.0 and not p.is_on_floor(), "3 primer salto", "vy=%.2f" % p.velocity.y)
	await _snap("jump")
	await _wait(0.15)
	await _tap("jump")
	await _wait(0.05)
	_check(p._animator.state == "double_jump_flip" and p.velocity.y > p.double_jump_velocity - 1.0,
			"4 segundo ESPACIO = doble salto con mortal", "%s vy=%.2f" % [p._animator.state, p.velocity.y])
	await _wait(0.15)
	await _snap("double_jump_flip")
	_check(p.rotation.is_zero_approx() and absf(p._model.rotation.x) < 0.2 and absf(p._model.rotation.z) < 0.2,
			"4b el mortal no rota el controlador (solo el hueso Hips)", "cuerpo %s, modelo %s" % [p.rotation, p._model.rotation])
	var vy_before: float = p.velocity.y
	await _tap("jump")
	await _wait(0.05)
	_check(p.velocity.y < vy_before, "5 tercer ESPACIO no salta", "vy %.2f -> %.2f" % [vy_before, p.velocity.y])
	await _wait_until(func(): return p.is_on_floor(), 3.0)
	await _wait(0.05)
	await _snap("landing")
	_check(p._can_double_jump, "6 aterrizar reinicia el doble salto", "")
	await _wait(0.6)


var _log := []


func _combat_tests() -> void:
	var p := _player
	var c: Node = p.get_combat()
	var dummy: Node = get_parent().get_node("DummyA") # en (5, 0, 30)
	c.attack_started.connect(func(n: String, _s: int, _ctx: String, crit: bool): _log.append(n + ("*" if crit else "")))
	var near := Vector3(5, 0.1, 31.3) # 1.3 m frente al muñeco

	# 7-9. Combos en el suelo.
	_reset_player(near, PI)
	c.meter.value = 0.0
	await _wait(0.5)
	await _combo_case([0.0], ["punch_right"], dummy, "7 un clic = golpe de derecha")
	await _combo_case([0.0, 0.15], ["punch_right", "punch_left"], dummy, "8 dos clics rápidos = derecha + izquierda", true)
	c.meter.value = 0.0
	await _combo_case([0.0, 0.15, 0.25], ["punch_right", "punch_left", "kick"], dummy, "9 tres clics = derecha + izquierda + patada", true)

	# 12. Medidor.
	var v: float = c.meter.value
	_check(v > 25.0, "12a el medidor sube al conectar (más con el combo)", "%.1f" % v)
	await _wait(2.6)
	_check(c.meter.value < v, "12b el medidor decae sin combate", "%.1f -> %.1f" % [v, c.meter.value])

	# 10. Clics lentos reinician el combo.
	await _combo_case([0.0, 1.0], ["punch_right", "punch_right"], dummy, "10 clics lentos reinician el combo")

	# Dirección: de espaldas al muñeco no se le pega.
	_reset_player(near, 0.0)
	await _wait(0.3)
	var h0: int = dummy.hits
	await _click()
	await _wait(0.6)
	_check(dummy.hits == h0, "el golpe respeta la dirección (de espaldas no conecta)", "golpes %d" % (dummy.hits - h0))
	_reset_player(near, PI)
	await _wait(0.6)

	# 11. Crítico: solo si el ataque empieza dentro de la ventana.
	c.meter.value = c.meter.max_value
	_log.clear()
	await _click()
	await _wait_until(func(): return c.meter.critical_window_open(), 1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_hud.png" % tag)) # HUD con la ventana abierta
	await _click()
	await _wait(0.3)
	await _snap("critical_strike")
	await _wait(0.9)
	_check(_log == ["punch_right", "critical_strike*"], "11a clic dentro de la ventana = crítico", str(_log))
	c.meter.value = c.meter.max_value
	_log.clear()
	await _click()
	await _wait(0.1)
	await _click() # demasiado pronto: queda en buffer y sale antes de que abra la ventana
	await _wait(1.0)
	_check(_log == ["punch_right", "punch_left"], "11b clic fuera de la ventana no es crítico", str(_log))
	c.meter.value = 0.0

	# H1–H8. Golpes fuertes y combos mixtos (L = liviano, H = fuerte).
	for case in [["H", ["hook"], "H1 golpe fuerte = gancho abierto"],
			["HH", ["hook", "elbow"], "H2 fuerte + fuerte = gancho + codazo"],
			["LH", ["punch_right", "elbow"], "H3 liviano + fuerte = derecha + codazo"],
			["HL", ["hook", "backfist"], "H4 fuerte + liviano = gancho + revés girando"],
			["LLLL", ["punch_right", "punch_left", "kick", "roundhouse"], "H5 cuatro livianos rematan con patada circular"],
			["HHHH", ["hook", "elbow", "knee", "hammer"], "H6 cuatro fuertes rematan con martillo"],
			["LLH", ["punch_right", "punch_left", "knee"], "H7 dos livianos + fuerte = rodillazo"]]:
		_reset_player(near, PI)
		c.meter.value = 0.0
		await _wait(0.7)
		_log.clear()
		for i in String(case[0]).length():
			c.meter.value = 0.0
			await _click(case[0][i] == "H")
			await _wait(0.2)
		await _wait(1.0)
		_check(_log == case[1], case[2], str(_log))
	# Remate: después de un remate el combo parte de nuevo.
	_reset_player(near, PI)
	await _wait(0.7)
	_log.clear()
	for i in 5:
		c.meter.value = 0.0 # sin medidor: que ningún golpe salga crítico
		await _click()
		await _wait(0.26 if i < 3 else 0.5) # el quinto clic entra cerca del punto de cancelación del remate
	await _wait(0.9)
	_check(_log == ["punch_right", "punch_left", "kick", "roundhouse", "punch_right"], "H8 tras el remate el combo vuelve a empezar", str(_log))
	# Contextos del golpe fuerte: agachado, en el aire y corriendo.
	_reset_player(near + Vector3(0, 0, 2), PI)
	await _wait(0.5)
	Input.action_press("crouch")
	await _wait(0.4)
	_log.clear()
	await _click(true)
	await _wait(0.2)
	await _snap("sweep")
	Input.action_release("crouch")
	await _wait(0.8)
	_check(_log == ["sweep"], "H9 agachado + fuerte = barrido en círculo", str(_log))
	_log.clear()
	await _tap("jump")
	await _wait(0.18)
	var vy0: float = p.velocity.y
	await _click(true)
	await _wait(0.14)
	await _snap("dive_kick")
	_check(_log == ["dive_kick"] and p.velocity.y < vy0 - 2.0, "H10 salto + fuerte = patada en picada", "%s, vy %.1f -> %.1f" % [str(_log), vy0, p.velocity.y])
	await _wait_until(func(): return p.is_on_floor(), 3.0)
	await _wait(0.6)
	_reset_player(Vector3(0, 0.1, 40), PI)
	await _wait(0.3)
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(0.8)
	_log.clear()
	await _click(true)
	await _wait(0.16)
	await _snap("shoulder_charge")
	var charge_speed := _hspeed()
	await _wait(0.6)
	Input.action_release("move_forward")
	Input.action_release("run")
	_check(_log == ["shoulder_charge"] and charge_speed > 8.0, "H11 correr + fuerte = embestida", "%s, %.1f m/s" % [str(_log), charge_speed])
	await _wait(0.5)
	c.meter.value = 0.0
	_reset_player(near, PI)
	await _wait(0.4)

	# 13 + contextual 2. Caminar + clic: golpe estándar sin congelar el movimiento.
	_reset_player(Vector3(0, 0.1, 20), PI)
	await _wait(0.4)
	Input.action_press("move_forward")
	await _wait(0.6)
	_log.clear()
	await _click()
	await _wait(0.15)
	var moving := _hspeed()
	_check(_log == ["punch_right"], "C2 caminar + clic = golpe estándar", str(_log))
	_check(c.is_attacking() and moving > 0.8, "13a el golpe frena pero no congela", "%.1f m/s" % moving)
	await _wait(0.7)
	_check(not c.is_attacking() and p._animator.state == "walk" and _hspeed() > 3.5,
			"13b vuelve a caminar al terminar", "%s %.1f m/s" % [p._animator.state, _hspeed()])

	# Contextual 1, 5, 6: correr + 1, 2 y 3 clics (cada caso arranca en la plaza abierta).
	await _run_case([0.0], ["run_punch"], "C1 correr + clic = golpe con impulso", true)
	await _run_case([0.0, 0.2], ["run_punch", "punch_left"], "C5 correr + 2 clics = derecha + izquierda")
	await _run_case([0.0, 0.2, 0.25], ["run_punch", "punch_left", "kick"], "C6 correr + 3 clics = combo con patada")

	# Contextual 3: salto + clic = golpe aéreo; segundo clic en el mismo salto no.
	_reset_player(near, PI)
	await _wait(0.5)
	_log.clear()
	await _tap("jump")
	await _wait(0.15)
	await _click()
	await _wait(0.12)
	await _snap("air_punch")
	await _wait(0.3)
	await _click()
	await _wait(0.2)
	_check(_log == ["air_punch"], "C3 salto + clic = golpe aéreo (1 por salto)", str(_log))
	await _wait_until(func(): return p.is_on_floor(), 3.0)
	await _wait(0.5)

	# Contextual 4: doble salto + clic = patada giratoria con impulso hacia abajo.
	_log.clear()
	await _tap("jump")
	await _wait(0.2)
	await _tap("jump")
	await _wait(0.1)
	var vy: float = p.velocity.y
	await _click()
	await _wait(0.12)
	await _snap("air_spin_kick")
	_check(_log == ["air_spin_kick"] and p.velocity.y < vy - 1.0, "C4 doble salto + clic = patada giratoria",
			"%s vy %.1f -> %.1f" % [str(_log), vy, p.velocity.y])
	await _wait_until(func(): return p.is_on_floor(), 3.0)
	await _wait(0.6)

	# Cadena de flujo: golpe → salto → golpe aéreo → aterrizaje.
	c.meter.value = 0.0
	_reset_player(near, PI)
	await _wait(0.5)
	_log.clear()
	await _click()
	await _wait(0.3)
	await _tap("jump")
	await _wait(0.12)
	await _click()
	var best_chain := 0
	for i in 60:
		await get_tree().physics_frame
		best_chain = maxi(best_chain, c.chain)
	_check(best_chain >= 3 and _log == ["punch_right", "air_punch"],
			"cadena golpe → salto → golpe aéreo → aterrizaje", "cadena x%d, %s, medidor %.1f" % [best_chain, str(_log), c.meter.value])

	# 14. Cámara y mundo.
	await _wait(0.5)
	_check(p._cam_pivot.global_position.distance_to(p.global_position) < 3.0
			and get_parent().has_node("Iglesia") and p._camera != null,
			"14 la cámara sigue al jugador y el mundo está intacto", "")


## Movimiento contextual: cada combinación se prueba por separado.
func _free_movement_tests() -> void:
	var p := _player
	var c: Node = p.get_combat()
	var open := Vector3(0, 0.1, 40)

	# Agacharse quieto, caminar agachado, moverse de lado y levantarse corriendo.
	_reset_player(open, PI)
	await _wait(0.4)
	Input.action_press("crouch")
	await _wait(0.3)
	_check(p.get_state_name() == "crouch" and p._animator.state == "crouch_idle" and p._body_shape.height < 1.5,
			"M1 Ctrl quieto = agachado (cápsula baja)", "%s %s h=%.1f" % [p.get_state_name(), p._animator.state, p._body_shape.height])
	Input.action_press("move_left")
	await _wait(0.5)
	await _snap("crouch_walk")
	_check(p._animator.state == "crouch_walk" and _hspeed() <= p.crouch_speed + 0.1 and _hspeed() > 1.0,
			"M2 agachado + mover = caminar agachado (lateral)", "%s %.1f m/s" % [p._animator.state, _hspeed()])
	Input.action_release("crouch")
	Input.action_press("run")
	await _wait(0.7)
	_check(p.get_state_name() == "run" and p._body_shape.height > 1.5, "M3 soltar Ctrl = levantarse corriendo", p.get_state_name())
	_reset_player(open, PI)
	await _wait(0.3)

	# Correr → deslizarse (con fricción) → saltar con el impulso.
	await _run_up(open)
	var v0 := _hspeed()
	Input.action_press("crouch")
	await _wait(0.05)
	var v1 := _hspeed()
	await _wait(0.12)
	await _snap("slide")
	await _wait(0.25)
	var v2 := _hspeed()
	_check(p.get_state_name() == "slide" and v1 > v0 and v2 < v1, "M4 correr + Ctrl = deslizamiento con fricción",
			"%s %.1f -> %.1f -> %.1f m/s" % [p.get_state_name(), v0, v1, v2])
	await _tap("jump")
	await _wait(0.1)
	_check(p.get_state_name() == "jump" and _hspeed() > 5.0, "M5 deslizamiento → salto conserva el impulso",
			"%s %.1f m/s" % [p.get_state_name(), _hspeed()])
	await _wait_until(func(): return p.is_on_floor(), 2.0)
	await _wait(0.1)
	_check(p.get_state_name() == "slide", "M6 aterrizar con Ctrl corriendo = deslizarse", p.get_state_name())
	_reset_player(open, PI)
	await _wait(0.5)

	# Pendiente: en la rampa de la escalinata se frena menos que en plano.
	var flat_loss := await _slide_loss(Vector3(0, 0.1, 30))
	var slope_loss := await _slide_loss(Vector3(0, 0.85, 0.9))
	_check(slope_loss < flat_loss - 0.3, "M7 cuesta abajo el deslizamiento frena menos",
			"pérdida en 0.3 s: plano %.2f, pendiente %.2f m/s" % [flat_loss, slope_loss])

	# Esquiva: cambia de dirección y conserva parte de la velocidad.
	_reset_player(open, PI)
	await _wait(0.3)
	Input.action_press("move_forward")
	await _wait(0.5)
	Input.action_press("move_right")
	Input.action_release("move_forward")
	await _key_tap(KEY_K)
	await _wait(0.06)
	await _snap("dodge_roll")
	var vd: Vector3 = p.velocity
	_check(p.get_state_name() == "dodge" and vd.x > 6.0 and vd.z < -0.5,
			"M8 esquiva cambia la dirección y conserva parte del impulso", "v=(%.1f, %.1f)" % [vd.x, vd.z])
	Input.action_release("move_right")
	await _wait(0.8)

	# Atacar → esquivar → deslizarse.
	_reset_player(open, PI)
	await _wait(0.3)
	_log.clear()
	await _click()
	await _wait(0.2)
	Input.action_press("crouch")
	await _key_tap(KEY_K)
	var states := []
	for i in 40:
		await get_tree().physics_frame
		_follow()
		if states.is_empty() or states[-1] != p.get_state_name():
			states.append(p.get_state_name())
	_check(_log == ["punch_right"] and "dodge" in states and "slide" in states and not c.is_attacking(),
			"M9 atacar → esquivar → deslizarse", str(states))
	Input.action_release("crouch")
	_reset_player(open, PI)
	await _wait(0.5)

	# Correr → deslizarse → golpear: barrida sin perder el deslizamiento.
	await _run_up(open)
	Input.action_press("crouch")
	await _wait(0.1)
	_log.clear()
	await _click()
	await _wait(0.12)
	await _snap("slide_kick")
	_check(_log == ["slide_kick"] and p.get_state_name() == "slide" and _hspeed() > 4.0,
			"M10 deslizarse + clic = barrida sin frenar", "%s %s %.1f m/s" % [str(_log), p.get_state_name(), _hspeed()])
	Input.action_release("crouch")
	_reset_player(open, PI)
	await _wait(0.6)

	# Saltar → aterrizar agachado → contraatacar.
	await _tap("jump")
	await _wait(0.3)
	Input.action_press("crouch")
	await _wait_until(func(): return p.is_on_floor(), 2.0)
	await _wait(0.1)
	var landed: String = p.get_state_name()
	_log.clear()
	await _click() # todavía agachado: contraataque
	await _wait(0.04)
	Input.action_release("crouch")
	await _wait(0.08)
	await _snap("rising_uppercut")
	_check(landed == "crouch" and _log == ["rising_uppercut"] and p.get_state_name() != "crouch",
			"M11 aterrizar agachado → contraataque ascendente", "%s, %s, %s" % [landed, str(_log), p.get_state_name()])
	await _wait(0.8)

	# Aterrizajes contextuales.
	var clips := {}
	clips["salto simple"] = await _landing_case(false, false, false)
	clips["doble salto quieto"] = await _landing_case(true, false, false)
	clips["ataque aéreo"] = await _landing_case(false, true, false)
	clips["doble salto corriendo"] = await _landing_case(true, false, true)
	_check(clips["salto simple"] == "landing_light" and clips["doble salto quieto"] == "landing"
			and clips["ataque aéreo"] == "landing_heavy" and clips["doble salto corriendo"] == "dodge_roll",
			"M12 el aterrizaje depende de la acción previa", str(clips))

	# Correr → saltar: el salto aprovecha la velocidad de carrera; luego atacar y seguir corriendo.
	await _run_up(open)
	await _tap("jump")
	await _wait(0.15)
	var air_speed := _hspeed()
	_log.clear()
	await _click()
	await _wait_until(func(): return p.is_on_floor(), 2.0)
	var t := 0
	while p.get_state_name() != "run" and t < 90:
		await get_tree().physics_frame
		_follow()
		t += 1
	_check(air_speed > 7.0 and _log == ["air_punch"] and p.get_state_name() == "run",
			"M13 correr → saltar → atacar → caer → seguir corriendo",
			"%.1f m/s en el aire, %s, %s tras %.2f s" % [air_speed, str(_log), p.get_state_name(), t / 60.0])
	Input.action_release("run")
	Input.action_release("move_forward")
	await _wait(0.6)


## Personajes jugables, ranas oficinistas y ratas zombie.
func _character_tests() -> void:
	var p := _player
	var main := get_parent()
	# Cambio de personaje con Tab: otro modelo, mismo control.
	_reset_player(Vector3(0, 0.1, 40), PI)
	await _wait(0.3)
	var before: String = p.get_character_name()
	await _key_tap(KEY_TAB)
	await _wait(0.2)
	var start: Vector3 = p.global_position
	Input.action_press("move_forward")
	await _wait(0.8)
	await _snap("eloisa")
	Input.action_release("move_forward")
	_check(before == "Bernardo" and p.get_character_name() == "Eloísa" and p.global_position.distance_to(start) > 2.0
			and p._animator.state in ["walk", "idle"],
			"P1 Tab cambia a Eloísa y se controla igual", "%s → %s, %.1f m" % [before, p.get_character_name(), p.global_position.distance_to(start)])
	await _key_tap(KEY_TAB)
	await _wait(0.3)
	_check(p.get_character_name() == "Bernardo", "P2 Tab vuelve a Bernardo", p.get_character_name())

	# Ranas oficinistas: caminan solas.
	var frogs := []
	for i in 5:
		frogs.append(main.get_node("Oficinista%d" % (i + 1)))
	var pos0 := frogs.map(func(f): return f.global_position)
	await _wait(3.0)
	var moved := 0
	for i in 5:
		if frogs[i].global_position.distance_to(pos0[i]) > 0.8:
			moved += 1
	_check(moved >= 3, "P3 las ranas oficinistas caminan solas", "%d de 5 se movieron en 3 s" % moved)

	# Rata zombie: persigue y golpea al jugador.
	_reset_player(Vector3(0, 0.1, 40), PI)
	p.health = p.max_health
	var rat: Node = main.spawn_rat(Vector3(0, 0.1, 35.5), "RataPrueba")
	rat.dodge_chance = 0.0 # estas tres pruebas miden la pelea básica, sin esquivas
	var t := 0
	while p.health >= p.max_health and t < 480:
		await get_tree().physics_frame
		_follow()
		t += 1
		if t == 140:
			await _snap("rat_chase")
	_check(p.health < p.max_health, "P4 la rata persigue y golpea al jugador",
			"vida %.0f tras %.1f s (rata a 4.5 m)" % [p.health, t / 60.0])
	# El jugador la mata a golpes.
	var clicks := 0
	while not rat.is_dead() and clicks < 14:
		var to: Vector3 = rat.global_position - p.global_position
		p.face_direction(Vector3(to.x, 0, to.z))
		await _click()
		await _wait(0.35)
		clicks += 1
	await _wait(0.3)
	await _snap("rat_death")
	_check(rat.is_dead(), "P5 la rata muere a golpes", "%d golpes" % clicks)
	await _wait(0.8)
	_check(p.cheers >= 1 and p._animator.is_action_playing(), "P5b el jugador festeja al derrotarla (clip retargeteado de KayKit)", "%d festejos" % p.cheers)
	await _snap("cheer")
	rat.respawn_time = 0.6
	await _wait(1.0)
	_check(not rat.is_dead() and rat.health == rat.max_health, "P6 la rata reaparece en su guarida", "")
	rat.queue_free()
	await _rat_tests()
	await _life_tests()
	p.health = p.max_health
	await _wait(0.3)


## Vida de los personajes: saludo, uso de objetos, pestañeo, pelo y media vuelta.
func _life_tests() -> void:
	var p := _player
	var main := get_parent()
	# G1. Una rana saluda cuando el jugador se le acerca.
	var frog: Node = main.get_node("Oficinista2")
	frog._greet_cd = 0.0
	_reset_player(frog.global_position + Vector3(1.6, 0.1, 1.2), 0.0)
	await _wait_until(func(): return frog.greetings > 0, 3.0)
	await _wait(0.5)
	_cam.look_at_from_position(frog.global_position + Vector3(2.6, 1.6, 3.2), frog.global_position + Vector3(0.4, 1.0, 0.4))
	await _snap("frog_wave")
	_check(frog.greetings >= 1 and frog.animator.is_action_playing(), "G1 la rana saluda al jugador que pasa cerca", "%d saludos" % frog.greetings)
	# G2. Los objetos se usan: la rana del café (variante 7 no está en la plaza; la 0 lleva carpeta) lee su carpeta.
	var holder: Node = main.get_node("Oficinista1")
	var carry: Node = holder.model.find_child("PropCarry", true, false)
	var used := false
	if carry:
		carry.use_now(0)
		for i in 50:
			await get_tree().physics_frame
			used = used or carry.using == 0
		_cam.look_at_from_position(holder.global_position + Vector3(1.8, 1.5, 2.4), holder.global_position + Vector3(0, 1.1, 0))
		await _snap("frog_use_prop")
	_check(carry != null and used, "G2 la rana usa el objeto que lleva (pose de agarre + gesto de uso)", "PropCarry %s" % ("ok" if carry else "ausente"))
	# G3. Pestañeo: la malla de párpados aparece y desaparece sola.
	var lids: Node3D = p._model.find_child("Lids", true, false)
	var seen_closed := false
	var seen_open := false
	if lids:
		for i in 480:
			await get_tree().process_frame
			seen_closed = seen_closed or lids.visible
			seen_open = seen_open or not lids.visible
			if seen_closed and seen_open:
				break
	_check(lids != null and seen_closed and seen_open, "G3 el personaje pestañea", "cerrado %s, abierto %s" % [seen_closed, seen_open])
	# G4. Pelo dinámico: al correr y frenar, los huesos Dyn_* se mueven respecto del reposo.
	_reset_player(Vector3(0, 0.1, 40), PI)
	await _wait(0.4)
	var skel: Skeleton3D = p._model.find_child("Skeleton3D", true, false)
	var dyn := []
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).begins_with("Dyn_"):
			dyn.append(i)
	var hair: Node = p._model.find_child("BoneDynamics", true, false)
	var swing := 0.0
	Input.action_press("move_forward")
	Input.action_press("run")
	# Por tiempo y no por cuadros: a muchos FPS, 70 cuadros no alcanzan para tomar velocidad.
	var until := Time.get_ticks_msec() + 1100
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if hair:
			swing = maxf(swing, hair.deflection)
	await _snap("hair_run")
	# G5. Media vuelta: invertir el input corriendo dispara el gesto.
	var turns0: int = p.turns
	Input.action_release("move_forward")
	Input.action_press("move_back")
	await _wait(0.12)
	await _snap("turn_180")
	await _wait(0.5)
	Input.action_release("move_back")
	Input.action_release("run")
	_check(dyn.size() > 0 and swing > 0.03, "G4 el pelo se mueve con el personaje", "%d huesos dinámicos, giro máx %.0f°" % [dyn.size(), rad_to_deg(swing)])
	_check(p.turns > turns0, "G5 invertir la marcha corriendo hace la media vuelta", "%d" % (p.turns - turns0))
	await _wait(0.5)
	_reset_player(Vector3(0, 0.1, 40), PI)
	await _wait(0.3)


## Ratas: armas con daño distinto, tipos y habilidades especiales.
func _rat_tests() -> void:
	var p := _player
	var main := get_parent()
	var spot := Vector3(0, 0.1, 40)
	# R1. El arma define el daño: bate (24) contra garras de una veloz (9).
	_reset_player(spot, PI)
	p.health = p.max_health
	await _wait(0.3)
	var bat: Node = main.spawn_rat(spot + Vector3(0, 0, -2.2), "RataBate", 3)
	bat.dodge_chance = 0.0
	await _wait_until(func(): return p.health < p.max_health, 6.0)
	var lost_bat: float = p.max_health - p.health
	await _snap("rat_bat")
	bat.queue_free()
	p.health = p.max_health
	await _wait(1.0)
	var fast: Node = main.spawn_rat(spot + Vector3(0, 0, -6.0), "RataVeloz", 1)
	fast.dodge_chance = 0.0
	await _wait(0.5)
	var top_speed := 0.0
	var t := 0
	while p.health >= p.max_health and t < 420:
		await get_tree().physics_frame
		top_speed = maxf(top_speed, fast.hspeed())
		t += 1
	var lost_claw: float = p.max_health - p.health
	_check(is_equal_approx(lost_bat, 24.0) and is_equal_approx(lost_claw, 9.0), "R1 cada arma hace su propio daño",
			"bate %.0f, garras de la veloz %.0f" % [lost_bat, lost_claw])
	_check(top_speed > 2.8, "R2 la rata veloz corre más que las demás", "%.1f m/s (base 1,7)" % top_speed)
	# R3. Esquiva: con probabilidad 1 evita el golpe del jugador.
	fast.dodge_chance = 1.0
	fast.health = fast.max_health
	p.health = p.max_health
	await _wait(0.6)
	var hp0: float = fast.health
	for i in 3:
		var to: Vector3 = fast.global_position - p.global_position
		p.face_direction(Vector3(to.x, 0, to.z))
		await _click()
		await _wait(0.12)
		if i == 0:
			await _snap("rat_dodge")
		await _wait(0.5)
	_check(fast.dodges >= 1 and fast.health > hp0 - 25.0, "R3 la rata veloz esquiva golpes", "%d esquivas, vida %.0f de %.0f" % [fast.dodges, fast.health, hp0])
	fast.queue_free()
	# R4. Lanzadora: tira piedras desde lejos y la piedra hace daño.
	_reset_player(spot, PI)
	p.health = p.max_health
	await _wait(0.5)
	var thrower: Node = main.spawn_rat(spot + Vector3(0, 0, -8.0), "RataLanzadora", 4)
	t = 0
	var far := INF
	while p.health >= p.max_health and t < 480:
		await get_tree().physics_frame
		t += 1
		if thrower.throws == 1 and t % 6 == 0 and is_instance_valid(thrower.last_stone):
			_cam.look_at_from_position(p.global_position + Vector3(4, 2.2, 3), p.global_position + Vector3(0, 1, -3))
	far = thrower.global_position.distance_to(p.global_position)
	await _snap("rat_throw")
	_check(thrower.throws >= 1 and p.health < p.max_health and far > 4.0, "R4 la lanzadora acierta una pedrada desde lejos",
			"%d piedras, vida %.0f, a %.1f m" % [thrower.throws, p.health, far])
	thrower.queue_free()
	# R5. Bruto: embiste en línea recta y los golpes no lo interrumpen.
	_reset_player(spot, PI)
	p.health = p.max_health
	await _wait(0.5)
	var brute: Node = main.spawn_rat(spot + Vector3(0, 0, -7.5), "RataBruta", 8)
	var charged := false
	var charge_speed := 0.0
	t = 0
	while t < 360 and p.health >= p.max_health:
		await get_tree().physics_frame
		t += 1
		if brute.state == brute.State.CHARGE:
			charged = true
			charge_speed = maxf(charge_speed, brute.hspeed())
	await _snap("rat_charge")
	var before: float = brute.health
	brute.take_hit({"damage": 10.0, "knockback": Vector3(0, 0, -6), "critical": false, "attacker": p})
	_check(charged and charge_speed > 5.5 and p.health < p.max_health, "R5 el bruto embiste y conecta", "%.1f m/s, vida del jugador %.0f" % [charge_speed, p.health])
	_check(brute.stun <= 0.0 and brute.health == before - 10.0 and brute.max_health > 90.0, "R6 el bruto aguanta: no se aturde y tiene más vida",
			"aturdido %.2f s, vida máx %.0f" % [maxf(brute.stun, 0.0), brute.max_health])
	brute.queue_free()
	# R7. Saltadora: salta sobre el jugador desde lejos.
	_reset_player(spot, PI)
	p.health = p.max_health
	await _wait(0.5)
	var leaper: Node = main.spawn_rat(spot + Vector3(0, 0, -5.5), "RataSaltadora", 7)
	leaper._special_cd = 0.3
	var peak := 0.0
	var pounced := false
	t = 0
	while t < 300 and not (pounced and leaper.is_on_floor() and leaper.state != leaper.State.POUNCE):
		await get_tree().physics_frame
		t += 1
		if leaper.state == leaper.State.POUNCE:
			if not pounced:
				_cam.look_at_from_position(spot + Vector3(5, 1.6, -2.5), spot + Vector3(0, 1.0, -2.5))
			pounced = true
			peak = maxf(peak, leaper.global_position.y)
			if peak > 0.7 and leaper.velocity.y < 0.5 and _frames.size() < 400 and t % 400 != 0 and not has_meta("pounce_snap"):
				set_meta("pounce_snap", true)
				await _snap("rat_pounce")
	_check(pounced and peak > 0.6, "R7 la saltadora se lanza por el aire", "altura %.2f m" % peak)
	leaper.queue_free()
	# R8. Vieja: su grito enfurece a las ratas cercanas.
	_reset_player(spot, PI)
	p.health = p.max_health
	await _wait(0.5)
	var elder: Node = main.spawn_rat(spot + Vector3(2, 0, -9.0), "RataVieja", 9)
	var ally: Node = main.spawn_rat(spot + Vector3(-4, 0, -12.0), "RataAliada", 0)
	await _wait_until(func(): return ally.enraged > 0.0, 5.0)
	await _snap("rat_howl")
	_check(ally.enraged > 0.0 and elder.enraged <= 0.0, "R8 el grito de la vieja enfurece a las demás", "furia de la aliada %.1f s" % ally.enraged)
	elder.queue_free()
	ally.queue_free()
	p.health = p.max_health
	_reset_player(spot, PI)
	await _wait(0.4)


## Vehículos: criterios de aceptación 1–12 más derrape, salida bloqueada y audio.
func _vehicle_tests() -> void:
	var p := _player
	var main := get_parent()
	var car: RigidBody3D = main.get_node("Sedan")
	var vi: Node = main.get_node("VehicleInteraction")
	var hud: Control = main.get_node("VehicleHUDLayer/VehicleHUD")
	_park(car, Vector3(0, 0.7, 44), PI) # mirando a la iglesia (-Z), plaza abierta
	await _wait(1.2)

	# 1. Acercarse: aparece el indicador.
	var door: Vector3 = car.door_global()
	var out := (door - car.global_position) * Vector3(1, 0, 1)
	_reset_player(door + out.normalized() * 1.0 + Vector3(0, 0.1, 0), atan2(-out.x, -out.z))
	await _wait(0.4)
	_check(vi.prompt_visible(), "V1 al acercarse aparece «E · Conducir»", "")
	# 2. Subir: transición animada hasta el asiento.
	await _key_tap(KEY_E)
	var frames := 0
	var saw_walk := false
	while not vi.is_driving() and frames < 120:
		await get_tree().physics_frame
		_follow_car(car)
		frames += 1
		saw_walk = saw_walk or p._animator.state == "walk"
	await _wait(0.1)
	var seat_gap: float = p.global_position.distance_to(car.seat_global().origin)
	_check(vi.is_driving() and saw_walk and frames > 30 and seat_gap < 0.05 and p._animator.state == "drive_sit",
			"V2 transición animada de entrada y conductor sentado", "%.2f s, a %.3f m del asiento" % [frames / 60.0, seat_gap])
	await _snap("car_seated")
	_check(hud.is_shown(), "V12a el HUD aparece al subir", "")
	var idle_freq: float = car.audio.engine_frequency()

	# 3–5. Acelerar en la recta larga detrás de la plaza (z = 58, de x = -60 hacia +X).
	_park(car, Vector3(-60, 0.7, 58), PI * 0.5)
	await _wait(0.8)
	Input.action_press("move_forward")
	await _wait(0.25)
	_check(car.speed_kmh() > 2.0, "V3 responde de inmediato al acelerar", "%.1f km/h a los 0,25 s" % car.speed_kmh())
	var samples := []
	var gears := {}
	var hud_ok := true
	for i in 10:
		await _wait(0.4)
		_follow_car(car)
		samples.append(roundi(car.speed_kmh()))
		gears[car.transmission.gear_label()] = true
		await RenderingServer.frame_post_draw
		hud_ok = hud_ok and absf(hud.displayed_kmh - car.speed_kmh()) <= 1.5
		if i == 7:
			await _snap("car_accel")
	var rising := true
	for i in samples.size() - 1:
		rising = rising and samples[i + 1] >= samples[i]
	_check(rising and samples[-1] > 60, "V4 la velocidad sube de forma progresiva", "%s km/h · marchas %s" % [str(samples), str(gears.keys())])
	_check(hud_ok, "V5 el velocímetro muestra la velocidad física real", "diferencia ≤ 1,5 km/h en 10 muestras")
	_check(car.audio.engine_frequency() > idle_freq * 1.8, "V13 la frecuencia del motor sigue las RPM",
			"%.0f Hz en ralentí → %.0f Hz acelerando" % [idle_freq, car.audio.engine_frequency()])
	# Cámara: actual, detrás del auto y a distancia razonable.
	await _wait(0.6) # la cámara alcanza al auto antes de medirla
	var cam: Camera3D = vi._camera_for(car).camera
	var rel: Vector3 = cam.global_position - car.global_position
	_check(cam.is_current() and rel.length() > 3.0 and rel.length() < 13.0 and rel.normalized().dot(car.global_transform.basis.z) < -0.3,
			"V8 la cámara sigue al vehículo desde atrás", "a %.1f m" % rel.length())
	# Derrape: a velocidad, girar + freno de mano.
	Input.action_press("move_left")
	Input.action_press("jump")
	var max_slip := 0.0
	for i in 30:
		await get_tree().physics_frame
		max_slip = maxf(max_slip, car.physics.slip)
	await _snap("car_drift")
	Input.action_release("jump")
	Input.action_release("move_left")
	_check(max_slip > 3.0, "V14 freno de mano + giro = derrape", "deslizamiento trasero %.1f m/s" % max_slip)

	# 6. Frenar.
	Input.action_release("move_forward")
	Input.action_press("move_back")
	var braking := [roundi(car.speed_kmh())]
	var t := 0
	while car.forward_speed() > 0.5 and t < 600:
		await get_tree().physics_frame
		t += 1
		if t % 20 == 0:
			braking.append(roundi(car.speed_kmh()))
	var falling := true
	for i in braking.size() - 1:
		falling = falling and braking[i + 1] <= braking[i]
	_check(falling and car.forward_speed() <= 0.5, "V6 al frenar la velocidad baja hasta detenerse", "%s km/h en %.1f s" % [str(braking), t / 60.0])
	# 7. Reversa manteniendo S.
	await _wait(1.6)
	_check(car.forward_speed() < -1.0 and car.transmission.gear_label() == "R", "V7 marcha atrás",
			"%.1f km/h, marcha %s" % [car.forward_speed() * 3.6, car.transmission.gear_label()])
	Input.action_release("move_back")
	await _wait(1.5)

	# 9. Colisión: contra la fachada de la iglesia a fondo.
	_park(car, Vector3(0, 0.7, 26), PI)
	await _wait(0.8)
	var impacts := [0]
	var on_impact := func(_s): impacts[0] += 1
	car.impact.connect(on_impact)
	Input.action_press("move_forward")
	var min_z := 99.0
	for i in 300:
		await get_tree().physics_frame
		_follow_car(car)
		min_z = minf(min_z, car.global_position.z)
		if i == 150:
			await _snap("car_wall")
	Input.action_release("move_forward")
	car.impact.disconnect(on_impact)
	_check(min_z > 0.5 and impacts[0] > 0, "V9 choca con la iglesia y no la atraviesa",
			"z mínima %.2f (fachada en 0), %d impactos" % [min_z, impacts[0]])
	Input.action_press("move_back")
	await _wait(1.0)
	Input.action_release("move_back")
	await _wait(1.5)

	# 10–12. Bajar: sin quedar atrapado, recupera el control, el HUD se va.
	await _key_tap(KEY_E)
	t = 0
	while vi.is_driving() or vi.mode != 0:
		await get_tree().physics_frame
		t += 1
		if t > 120:
			break
	await _wait(0.5)
	var gap: float = (p.global_position - car.global_position).length()
	_check(not vi.is_driving() and p.is_on_floor() and gap > 1.2, "V10 baja sin quedar atrapado",
			"a %.1f m del auto, en el suelo: %s" % [gap, p.is_on_floor()])
	var start: Vector3 = p.global_position
	Input.action_press("move_left")
	await _wait(0.6)
	Input.action_release("move_left")
	_check(p.global_position.distance_to(start) > 1.0 and p._camera.is_current(), "V11 el personaje recupera los controles y su cámara",
			"%.1f m caminando" % p.global_position.distance_to(start))
	_check(not hud.visible, "V12b el HUD desaparece al bajar", "")

	# Puerta contra un muro: baja por el otro lado.
	_park(car, Vector3(-28.05, 0.7, 18.0), PI) # lado del conductor (+X local = -X mundo) contra la casa
	await _wait(1.0)
	vi._begin_enter(car)
	while not vi.is_driving():
		await get_tree().physics_frame
	await _key_tap(KEY_E)
	t = 0
	while vi.mode != 0 and t < 120:
		await get_tree().physics_frame
		t += 1
	await _wait(0.3)
	_check(p.global_position.x > car.global_position.x + 0.8 and p.is_on_floor(), "V10b con la puerta bloqueada baja por el otro lado",
			"jugador x %.1f, auto x %.1f" % [p.global_position.x, car.global_position.x])
	_park(car, Vector3(8.5, 0.7, 15.0), deg_to_rad(-25.0))
	_reset_player(Vector3(0, 0.1, 40), PI)
	await _wait(0.5)


func _park(car: RigidBody3D, pos: Vector3, yaw: float) -> void:
	car.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO


func _follow_car(car: Node3D) -> void:
	var target := car.global_position + Vector3(0, 1.0, 0)
	_cam.look_at_from_position(target + Vector3(6.0, 3.0, 4.0), target)


func _run_up(pos: Vector3) -> void:
	_reset_player(pos, PI)
	await _wait(0.2)
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(0.7)


## Velocidad perdida en 0.3 s de deslizamiento hacia +Z partiendo a 7 m/s.
func _slide_loss(pos: Vector3) -> float:
	_reset_player(pos, 0.0)
	await _wait(0.25)
	_player.velocity = Vector3(0, 0, 7.0)
	Input.action_press("crouch")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var a := _hspeed()
	await _wait(0.3)
	var b := _hspeed()
	Input.action_release("crouch")
	await _wait(0.5)
	return a - b


func _landing_case(double: bool, attack: bool, running: bool) -> String:
	if running:
		await _run_up(Vector3(0, 0.1, 40))
	else:
		_reset_player(Vector3(0, 0.1, 40), PI)
		await _wait(0.3)
	await _tap("jump")
	await _wait(0.2)
	if double:
		await _tap("jump")
		await _wait(0.1)
	if attack:
		await _click()
	await _wait_until(func(): return _player.is_on_floor(), 3.0)
	await get_tree().physics_frame
	var clip: String = _player._landing_clip if _player.get_state_name() == "landing" else _player.get_state_name()
	Input.action_release("run")
	Input.action_release("move_forward")
	await _wait(0.7)
	return clip


func _key_tap(code: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().physics_frame
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)


## Clics en los tiempos dados (s desde el primero) y verifica la secuencia y los golpes.
func _combo_case(times: Array, expected: Array, dummy: Node, label: String, snaps := false) -> void:
	_log.clear()
	var h0: int = dummy.hits
	var t := 0.0
	for i in times.size():
		await _wait(times[i] - t if i > 0 else 0.0)
		t = times[i]
		await _click()
		if snaps:
			await _wait(0.1)
			t += 0.1
			await _snap(expected[i])
	await _wait(1.2)
	_check(_log == expected and dummy.hits == h0 + expected.size(), label,
			"%s, %d golpes" % [str(_log), dummy.hits - h0])


func _run_case(times: Array, expected: Array, label: String, snap := false) -> void:
	_reset_player(Vector3(0, 0.1, 40), PI)
	await _wait(0.3)
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(0.8)
	_log.clear()
	var c: Node = _player.get_combat()
	var t := 0.0
	var min_speed := 999.0
	var max_speed := 0.0
	for i in times.size():
		await _wait(times[i] - t if i > 0 else 0.0)
		t = times[i]
		await _click()
	for i in 45:
		await get_tree().physics_frame
		_follow()
		if snap and i == 8:
			await _snap(expected[0])
		if c.is_attacking():
			min_speed = minf(min_speed, _hspeed())
			max_speed = maxf(max_speed, _hspeed())
	Input.action_release("run")
	Input.action_release("move_forward")
	await _wait(0.6)
	_check(_log == expected and min_speed > 3.0 and max_speed <= _player.run_speed + 3.0, label,
			"%s, velocidad %.1f–%.1f m/s" % [str(_log), min_speed, max_speed])


## Ataque simulado con la tecla J (misma ruta que un evento real; un
## InputEventAction sintético reinicia las acciones presionadas con action_press).
## Golpe liviano (J) o fuerte (L).
func _click(heavy := false) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = KEY_L if heavy else KEY_J
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().physics_frame
	var up := InputEventKey.new()
	up.physical_keycode = KEY_L if heavy else KEY_J
	up.pressed = false
	Input.parse_input_event(up)
	_follow()


# --- Utilidades de prueba -------------------------------------------------------

func _check(ok: bool, name: String, detail: String) -> void:
	print("[check] %s %s" % ["PASS" if ok else "FAIL", name]) # progreso en vivo
	_results.append("%s  %s%s" % ["PASS" if ok else "FAIL", name, ("  (" + detail + ")") if detail != "" else ""])


func _reset_player(pos: Vector3, facing: float) -> void:
	for a in ["move_forward", "move_back", "move_left", "move_right", "run", "jump", "crouch"]:
		Input.action_release(a)
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player._model.rotation.y = facing
	_player._yaw = 0.0 # cámara siempre igual: las direcciones de input son deterministas


func _hspeed() -> float:
	return Vector2(_player.velocity.x, _player.velocity.z).length()


## Espera en tiempo de física "real" (cuenta frames, no se ve afectada por el hit-stop).
func _wait(seconds: float) -> void:
	var frames := ceili(seconds * Engine.physics_ticks_per_second)
	for i in frames:
		await get_tree().physics_frame
		_follow()


func _wait_until(cond: Callable, timeout: float) -> void:
	var frames := ceili(timeout * Engine.physics_ticks_per_second)
	for i in frames:
		if cond.call():
			return
		await get_tree().physics_frame
		_follow()


func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
	_follow()


func _follow() -> void:
	var target: Vector3 = _player.global_position + Vector3(0, 1.0, 0)
	_cam.look_at_from_position(target + Vector3(4.2, 0.6, 0.8), target)


func _snap(label: String) -> void:
	_follow()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var side := img.get_height()
	img = img.get_region(Rect2i((img.get_width() - side) / 2, 0, side, side))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(320, 320, Image.INTERPOLATE_LANCZOS)
	_frames.append(img)
