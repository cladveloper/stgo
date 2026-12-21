extends RefCounted
## NPCSpawner: puebla Santiago Centro reutilizando los assets y comportamientos
## existentes (chr-frog-office-01 / OfficeWorker y chr-rat-zombie-01 / RatZombie).
## Los peatones aparecen en veredas y paseos peatonales, nunca en la calzada.

const FrogOffice := preload("res://asset-library/characters/chr-frog-office-01/source/generator.gd")
const RatZombieModel := preload("res://asset-library/characters/chr-rat-zombie-01/source/generator.gd")
const OfficeWorker := preload("res://scripts/npc/office_worker.gd")
const RatZombie := preload("res://scripts/npc/rat_zombie.gd")
const CharacterCatalog := preload("res://scripts/kit/character_catalog.gd")
const CarabineroSpawner := preload("res://scripts/npc/carabinero_spawner.gd")

const FROG_VARIANTS := [0, 6, 2, 9, 4, 1, 7, 3, 5, 8]
const RAT_VARIANTS := [0, 6, 3, 9, 8, 4, 1, 7]

## Carabineros (patrulla, tránsito, guardia): scripts/npc/carabinero_spawner.gd.
## Queda como miembro: completa las parejas junto a las patrullas al final del cuadro.
var carabineros := CarabineroSpawner.new()


func spawn_all(parent: Node3D, player: CharacterBody3D, ped_nav: RefCounted, player_spawn: Vector3,
		occupancy: RefCounted = null, road_system: RefCounted = null) -> void:
	var routes: Array = ped_nav.get_all_walk_routes()
	if routes.is_empty():
		routes = [[player_spawn + Vector3(3, 0, 2), player_spawn + Vector3(3, 0, 14)]]

	# Priorizar rutas cercanas al centro/spawn para que los primeros oficinistas sean visibles al iniciar.
	routes.sort_custom(func(a: Array, b: Array) -> bool:
		return (a[0] as Vector3).distance_to(player_spawn) < (b[0] as Vector3).distance_to(player_spawn)
	)

	var used_spawns: Array[Vector3] = []
	var frog_count := mini(18, routes.size())
	for i in frog_count:
		var frog: CharacterBody3D = OfficeWorker.new()
		frog.name = "Oficinista%d" % (i + 1)
		frog.setup(FrogOffice.build({"variant": FROG_VARIANTS[i % FROG_VARIANTS.size()]}), 1.55, 0.32)
		var route: Array = routes[i % routes.size()]
		frog.waypoints = route
		parent.add_child(frog)
		var sp: Vector3 = route[(i * 2) % route.size()] + Vector3(0, 0.05, 0)
		frog.global_position = sp
		used_spawns.append(sp)

	# Ratas urbanas en esquinas de vereda alejadas del punto de inicio inmediato.
	var corners: Array = ped_nav.alley_corners
	var rat_idx := 0
	for c in corners:
		var pos: Vector3 = c
		if pos.distance_to(player_spawn) < 55.0:
			continue
		if used_spawns.any(func(u: Vector3) -> bool: return u.distance_to(pos) < 2.0):
			continue
		if rat_idx >= 8:
			break
		spawn_rat(parent, player, pos + Vector3(0, 0.05, 0), "Rata%d" % (rat_idx + 1), RAT_VARIANTS[rat_idx % RAT_VARIANTS.size()])
		used_spawns.append(pos)
		rat_idx += 1

	if occupancy != null and road_system != null:
		carabineros.spawn_all(parent, player, ped_nav, occupancy, road_system, player_spawn)


func spawn_rat(parent: Node3D, player: CharacterBody3D, pos: Vector3, rat_name := "Rata", variant := 0) -> CharacterBody3D:
	var rat: CharacterBody3D = RatZombie.new()
	rat.name = rat_name
	rat.setup(RatZombieModel.build({"variant": variant}), 1.7, 0.32)
	rat.setup_profile(CharacterCatalog.rat_profile(variant))
	rat.target = player
	parent.add_child(rat)
	rat.global_position = pos
	rat.home = pos
	return rat
