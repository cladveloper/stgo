extends Node3D
## Escena principal del juego: Santiago Centro (Sector 01: Santo Domingo,
## Alameda, San Martín, San Antonio), construida desde datos reales de
## OpenStreetMap en estilo low poly pintado.

const PlayerScript := preload("res://scripts/player.gd")
const LightingRig := preload("res://scripts/lighting/lighting_rig.gd")
const LightingPresets := preload("res://scripts/lighting/lighting_presets.gd")
const CaptureTool := preload("res://scripts/tools/capture.gd")
const CloudLayer := preload("res://scripts/sky/cloud_layer.gd")
const CombatHUD := preload("res://scripts/combat/combat_hud.gd")
const VehicleInteraction := preload("res://scripts/vehicles/vehicle_interaction.gd")
const VehicleHUD := preload("res://scripts/vehicles/vehicle_hud.gd")
const SantiagoWorldManager := preload("res://scripts/world/santiago_world_manager.gd")
const VehicleSpawner := preload("res://scripts/world/vehicle_spawner.gd")

var world_manager: SantiagoWorldManager
var _player: CharacterBody3D


func _ready() -> void:
	_setup_input()
	var profile := LightingPresets.by_name(_user_arg("lighting", "cinematic"))
	var rig := LightingRig.new()
	add_child(rig)
	rig.apply(profile)
	_apply_perf_overrides(rig)
	add_child(CloudLayer.new(profile.sky_cloud_color))

	var t0 := Time.get_ticks_usec()
	world_manager = SantiagoWorldManager.new()
	world_manager.build_world(self)
	print("[main] Santiago Centro construido en %.1f ms" % [(Time.get_ticks_usec() - t0) / 1000.0])

	_spawn_player()
	world_manager.populate_actors(self, _player)
	_setup_vehicle_interaction()

	_build_combat_hud()
	var capture_tag := _user_arg("capture")
	if capture_tag.is_empty():
		_build_hud()
	else:
		var capture := CaptureTool.new()
		capture.tag = capture_tag
		capture.lighting_name = profile.display_name
		add_child(capture)


## Diagnóstico de GPU: --perf-off=shadows,softshadow,msaa,glow,fog,ssao,adjust desactiva
## efectos para medir su costo con --capture. No usar para el juego normal.
func _apply_perf_overrides(rig: Node) -> void:
	var off := _user_arg("perf-off").split(",", false)
	if off.is_empty():
		return
	var env: Environment = rig.environment
	if off.has("shadows"):
		rig.sun.shadow_enabled = false
	if off.has("msaa"):
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	if off.has("glow"):
		env.glow_enabled = false
	if off.has("fog"):
		env.fog_enabled = false
	if off.has("softshadow"):
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	if off.has("ssao"):
		env.ssao_enabled = false
	if off.has("adjust"):
		env.adjustment_enabled = false
	print("[main] perf-off: %s" % ", ".join(off))


func _user_arg(arg_name: String, default := "") -> String:
	var prefix := "--%s=" % arg_name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return default


func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT],
		"jump": [KEY_SPACE],
		"cam_left": [KEY_Z],
		"cam_right": [KEY_X],
		"interact": [KEY_E],
		"crouch": [KEY_CTRL, KEY_C],
		"dodge": [KEY_K],
		"switch_character": [KEY_TAB],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	InputMap.action_add_event("attack", key)
	if not InputMap.has_action("heavy"):
		InputMap.add_action("heavy")
	for k in [KEY_Q, KEY_L]:
		var hk := InputEventKey.new()
		hk.physical_keycode = k
		InputMap.action_add_event("heavy", hk)
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event("heavy", middle)
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("dodge", right_click)


func _spawn_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.set_script(PlayerScript)
	_player.position = world_manager.player_spawn
	_player.respawn_point = world_manager.player_spawn
	add_child(_player)
	_player._yaw = PI


func _setup_vehicle_interaction() -> void:
	var layer := CanvasLayer.new()
	layer.name = "VehicleHUDLayer"
	add_child(layer)
	var hud := VehicleHUD.new()
	hud.name = "VehicleHUD"
	layer.add_child(hud)
	var interaction := VehicleInteraction.new()
	interaction.name = "VehicleInteraction"
	add_child(interaction)
	interaction.setup(_player, hud)


func spawn_vehicle(config: Resource, pos: Vector3, yaw_deg: float, vehicle_name: String) -> RigidBody3D:
	return VehicleSpawner.spawn_vehicle(self, config, pos, yaw_deg, vehicle_name)


func spawn_rat(pos: Vector3, rat_name := "Rata", variant := 0) -> CharacterBody3D:
	return world_manager.spawn_rat(self, _player, pos, rat_name, variant)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "Santiago Centro (Sector 01: Santo Domingo · Alameda · San Martín · San Antonio)\n" \
			+ "WASD: moverse  ·  Shift: correr  ·  Espacio: saltar (2 veces: mortal)  ·  Ctrl/C: agacharse  ·  " \
			+ "Clic / J: golpe  ·  Tab: personaje  ·  E: subir/bajar auto  ·  Esc: mouse"
	label.position = Vector2(16, 12)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	layer.add_child(label)


func _build_combat_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CombatHUDLayer"
	add_child(layer)
	var hud := CombatHUD.new()
	hud.name = "CombatHUD"
	hud.combat = _player.get_combat()
	layer.add_child(hud)
