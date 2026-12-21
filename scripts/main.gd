extends Node3D
## Escena de prueba: iglesia colonial de Santiago en estilo low poly pintado,
## con una plaza alrededor y un personaje controlable.

const LP := preload("res://scripts/lowpoly.gd")
const PlayerScript := preload("res://scripts/player.gd")
const LightingRig := preload("res://scripts/lighting/lighting_rig.gd")
const LightingPresets := preload("res://scripts/lighting/lighting_presets.gd")
const CaptureTool := preload("res://scripts/tools/capture.gd")
const CloudLayer := preload("res://scripts/sky/cloud_layer.gd")

# Assets de la biblioteca (asset-library/). Cada uno expone build(params) -> Node3D.
const Church := preload("res://asset-library/buildings/bld-colonial-church-01/source/generator.gd")
const House := preload("res://asset-library/buildings/bld-colonial-house-01/source/generator.gd")
const Arcade := preload("res://asset-library/buildings/bld-arcade-gallery-01/source/generator.gd")
const EntelTower := preload("res://asset-library/buildings/bld-entel-tower-01/source/generator.gd")
const Universidad := preload("res://asset-library/buildings/bld-universidad-de-chile-01/source/generator.gd")
const RoundTree := preload("res://asset-library/vegetation/veg-tree-round-01/source/generator.gd")
const Palm := preload("res://asset-library/vegetation/veg-palm-01/source/generator.gd")
const GrassPatch := preload("res://asset-library/vegetation/veg-grass-patch-01/source/generator.gd")
const Bench := preload("res://asset-library/street-furniture/fur-bench-01/source/generator.gd")
const TrainingDummy := preload("res://asset-library/props/prop-training-dummy-01/source/generator.gd")
const CombatHUD := preload("res://scripts/combat/combat_hud.gd")
const FrogOffice := preload("res://asset-library/characters/chr-frog-office-01/source/generator.gd")
const RatZombieModel := preload("res://asset-library/characters/chr-rat-zombie-01/source/generator.gd")
const OfficeWorker := preload("res://scripts/npc/office_worker.gd")
const RatZombie := preload("res://scripts/npc/rat_zombie.gd")
const CharacterCatalog := preload("res://scripts/kit/character_catalog.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const VehiclePresets := preload("res://scripts/vehicles/vehicle_presets.gd")
const VehicleInteraction := preload("res://scripts/vehicles/vehicle_interaction.gd")
const VehicleHUD := preload("res://scripts/vehicles/vehicle_hud.gd")

## Recorridos de las ranas oficinistas: cada una camina por un costado de la
## plaza, así el eje central (fachada ↔ entrada) queda libre.
const OFFICE_ROUTES := [
	[Vector3(-14, 0, 6), Vector3(-14, 0, 20), Vector3(-11, 0, 34), Vector3(-8, 0, 44), Vector3(-15, 0, -6)],
	[Vector3(12, 0, 8), Vector3(14, 0, 22), Vector3(11, 0, 36), Vector3(8, 0, 46), Vector3(15, 0, -4)],
]
## Guaridas de las ratas zombie: detrás de la iglesia y en las esquinas.
const RAT_HOMES := [Vector3(-12, 0, -32), Vector3(14, 0, -44), Vector3(-30, 0, -36), Vector3(27, 0, -22), Vector3(-2, 0, -52), Vector3(34, 0, -40)]

## Variantes de las familias que aparecen en la plaza (ver character_catalog.gd).
const FROG_VARIANTS := [0, 6, 2, 9, 4, 1, 7]
## Cuchillo, veloz con piedras, bate, vieja que enfurece, bruto que embiste, lanzadora.
const RAT_VARIANTS := [0, 6, 3, 9, 8, 4]

const COL_PLAZA := Color("cdb98c")

## Fusiona cada asset por material al instanciarlo (LP.bake). --no-bake lo
## desactiva para comparar rendimiento.
var _bake := not OS.get_cmdline_user_args().has("--no-bake")


func _ready() -> void:
	_setup_input()
	# Preset elegible por línea de comandos: Godot --path . -- --lighting=legacy
	var profile := LightingPresets.by_name(_user_arg("lighting", "cinematic"))
	var rig := LightingRig.new()
	add_child(rig)
	rig.apply(profile)
	_apply_perf_overrides(rig)
	add_child(CloudLayer.new(profile.sky_cloud_color))
	var t0 := Time.get_ticks_usec()
	_build_ground()
	_build_church()
	_build_surroundings()
	print("[main] mundo construido en %.1f ms (bake=%s)" % [(Time.get_ticks_usec() - t0) / 1000.0, _bake])
	_spawn_player()
	_spawn_npcs()
	_spawn_vehicles()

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
		# E es subir/bajar de vehículos: el giro de cámara con teclado va en Z/X.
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
	# Ataque: clic izquierdo (el primer clic solo captura el mouse) o J.
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	InputMap.action_add_event("attack", key)
	# Golpe fuerte: Q, L o clic central.
	if not InputMap.has_action("heavy"):
		InputMap.add_action("heavy")
	for k in [KEY_Q, KEY_L]:
		var hk := InputEventKey.new()
		hk.physical_keycode = k
		InputMap.action_add_event("heavy", hk)
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event("heavy", middle)
	# Esquiva: clic derecho o K.
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("dodge", right_click)


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(240, 240)
	LP.mesh(self, plane, Vector3.ZERO, LP.mat(COL_PLAZA, 0.1, 2.8))
	LP.solid_box(self, Vector3(240, 1, 240), Vector3(0, -0.5, 0))

	# Muros invisibles para no salir de la plaza.
	for s in [-1, 1]:
		LP.solid_box(self, Vector3(1, 10, 140), Vector3(70 * s, 5, 0))
		LP.solid_box(self, Vector3(140, 10, 1), Vector3(0, 5, 70 * s))

	for p in [Vector3(-17, 0, 16), Vector3(17, 0, 30), Vector3(-26, 0, 34),
			Vector3(22, 0, -20), Vector3(-20, 0, -26), Vector3(0, 0, -42)]:
		_place(GrassPatch.build(), p)


func _build_church() -> void:
	# La fachada queda en z = 0, mirando a la plaza (+Z).
	_place(Church.build(), Vector3(0, 0, -Church.FACADE_Z)).name = "Iglesia"


func _build_surroundings() -> void:
	_place(Palm.build(), Vector3(-15, 0, 12))
	_place(Palm.build(), Vector3(14, 0, -34))

	for z in [6.0, 16.0, 26.0, 36.0]:
		_tree(Vector3(-20, 0, z), 1.0 + fmod(z, 7.0) * 0.04)
		_tree(Vector3(20, 0, z + 4.0), 1.05)
	for x in [-30.0, -18.0, 18.0, 30.0]:
		_tree(Vector3(x, 0, -48), 1.1)
	_tree(Vector3(-22, 0, -12), 0.95)
	_tree(Vector3(22, 0, -8), 1.0)

	# Casas coloniales a la izquierda.
	_house(Vector3(-34, 0, 18), Vector3(10, 6.5, 14), "#de9a48")
	_house(Vector3(-36, 0, 2), Vector3(12, 8.0, 12), "#e6b25c")
	_house(Vector3(-33, 0, -14), Vector3(10, 6.0, 14), "#cf7c3c")
	_house(Vector3(-24, 0, 44), Vector3(14, 7.0, 10), "#e0a452")
	# Casas detrás de la iglesia.
	_house(Vector3(-8, 0, -58), Vector3(16, 7.0, 10), "#d98d44")
	_house(Vector3(14, 0, -58), Vector3(14, 9.0, 10), "#e3ad5a")

	# Edificio con arcada a la derecha, con la galería hacia la plaza (-X).
	_place(Arcade.build({"length": 28.0}), Vector3(34, 0, 10), -90)

	for p in [Vector3(10, 0, 22), Vector3(-9, 0, 28), Vector3(26, 0, 40)]:
		_place(Bench.build(), p)

	# Torre Entel en el horizonte, fuera del área jugable, con la pantalla hacia la plaza.
	_place(EntelTower.build(), Vector3(-95, 0, -95), 45).name = "TorreEntel"
	# Casa Central de la U. de Chile tras el muro oeste, con la fachada hacia la plaza (+X).
	_place(Universidad.build({"depth": 36.0}), Vector3(-102, 0, 0), 90).name = "UniversidadDeChile"

	# Muñecos de entrenamiento: solo para las pruebas automáticas del modo captura.
	if not _user_arg("capture").is_empty():
		_place(TrainingDummy.build(), Vector3(5, 0, 30), 180).name = "DummyA"
		_place(TrainingDummy.build(), Vector3(-5, 0, 31), 180).name = "DummyB"


func _tree(pos: Vector3, s: float) -> void:
	_place(RoundTree.build({"scale": s}), pos).rotation.y = pos.x * 0.37 + pos.z * 0.11


func _house(pos: Vector3, size: Vector3, color: String) -> void:
	_place(House.build({"size": size, "color": color}), pos)


func _place(node: Node3D, pos: Vector3, rot_y_deg := 0.0) -> Node3D:
	if _bake and node.get_meta("bake", true):
		LP.bake(node)
	node.position = pos
	node.rotation_degrees.y = rot_y_deg
	add_child(node)
	return node


# --- Jugador y HUD -------------------------------------------------------

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 0.1, 26)
	add_child(player)


func _spawn_npcs() -> void:
	for i in FROG_VARIANTS.size():
		var frog: CharacterBody3D = OfficeWorker.new()
		frog.name = "Oficinista%d" % (i + 1)
		# Variantes alternadas: hombres (0–4) y mujeres (5–9).
		frog.setup(FrogOffice.build({"variant": FROG_VARIANTS[i % FROG_VARIANTS.size()]}), 1.55, 0.32)
		var route: Array = OFFICE_ROUTES[i % 2]
		frog.waypoints = route
		add_child(frog)
		frog.global_position = route[(i * 2) % route.size()]
	for i in RAT_HOMES.size():
		spawn_rat(RAT_HOMES[i], "Rata%d" % (i + 1), RAT_VARIANTS[i % RAT_VARIANTS.size()])


## Vehículos estacionados en la plaza, más la interacción y el HUD de conducción.
func _spawn_vehicles() -> void:
	spawn_vehicle(VehiclePresets.sedan(), Vector3(8.5, 0.6, 15.0), -25.0, "Sedan")
	spawn_vehicle(VehiclePresets.taxi(), Vector3(-9.0, 0.6, 19.0), 200.0, "Taxi")
	# Estacionamientos en los bordes de la plaza (la franja sur, z = 58, queda libre:
	# es la recta de aceleración de las pruebas). Este: taxis y Carabineros,
	# mirando a la plaza. Oeste: buses Red en fila.
	var east := [[VehiclePresets.taxi("taxi_midsize", "Taxi Mediano"), 38.0, "TaxiMediano"], [VehiclePresets.taxi("taxi_old", "Taxi Antiguo"), 31.0, "TaxiAntiguo"],
			[VehiclePresets.police("sedan"), -6.0, "CarabinerosSedan"], [VehiclePresets.police("suv"), -14.0, "CarabinerosSuv"],
			[VehiclePresets.police("pickup"), -22.0, "CarabinerosCamioneta"], [VehiclePresets.police("camaro"), -30.0, "CarabinerosCamaro"]]
	for v in east:
		spawn_vehicle(v[0], Vector3(62.0, 0.75, v[1]), -90.0, v[2])
	spawn_vehicle(VehiclePresets.bus("rigid", 0), Vector3(-63.0, 1.0, -40.0), 0.0, "BusRed506")
	spawn_vehicle(VehiclePresets.bus("electric", 3), Vector3(-63.0, 1.0, -22.0), 0.0, "BusRedElectrico516")
	spawn_vehicle(VehiclePresets.bus("articulated", 1), Vector3(-63.0, 1.0, 8.0), 0.0, "BusRedArticulado508")
	var layer := CanvasLayer.new()
	layer.name = "VehicleHUDLayer"
	add_child(layer)
	var hud := VehicleHUD.new()
	hud.name = "VehicleHUD"
	layer.add_child(hud)
	var interaction := VehicleInteraction.new()
	interaction.name = "VehicleInteraction"
	add_child(interaction)
	interaction.setup(get_node("Player"), hud)


func spawn_vehicle(config: Resource, pos: Vector3, yaw_deg: float, vehicle_name: String) -> RigidBody3D:
	var v: RigidBody3D = Vehicle.new()
	v.name = vehicle_name
	v.config = config
	add_child(v)
	v.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos)
	return v


## Crea una rata zombie que persigue al jugador (también la usan las pruebas).
func spawn_rat(pos: Vector3, rat_name := "Rata", variant := 0) -> CharacterBody3D:
	var rat: CharacterBody3D = RatZombie.new()
	rat.name = rat_name
	rat.setup(RatZombieModel.build({"variant": variant}), 1.7, 0.32)
	rat.setup_profile(CharacterCatalog.rat_profile(variant)) # arma y tipo de la ficha
	rat.target = get_node("Player")
	add_child(rat)
	rat.global_position = pos
	rat.home = pos
	return rat


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "WASD: moverse  ·  Shift: correr  ·  Espacio: saltar (2 veces: mortal)  ·  Ctrl/C: agacharse (corriendo: deslizarse)\n" \
			+ "Clic / J: golpe  ·  Clic derecho / K: esquivar  ·  Tab: cambiar personaje  ·  E: subir/bajar del auto  ·  Z/X: cámara  ·  Esc libera el mouse"
	label.position = Vector2(16, 12)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	layer.add_child(label)


func _build_combat_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CombatHUDLayer"
	add_child(layer)
	var hud := CombatHUD.new()
	hud.name = "CombatHUD"
	hud.combat = get_node("Player").get_combat()
	layer.add_child(hud)
