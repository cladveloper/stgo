extends RefCounted
## SantiagoWorldManager: orquesta la carga geográfica de OpenStreetMap y la
## construcción modular de Santiago Centro (Sector 01: Santo Domingo, Alameda,
## San Martín, San Antonio), integrando red vial, veredas exactas por borde,
## SpatialOccupancy (cero superposiciones), Palacio de La Moneda, Barrio Cívico,
## Plaza de Armas, Casa Central U. de Chile, Torre Entel, Cordillera, vegetación
## botánica MultiMesh, semáforos, letreros negros de Santiago, NPCs y tráfico.

const LP := preload("res://scripts/lowpoly.gd")
const LaMoneda := preload("res://asset-library/buildings/bld-palacio-la-moneda-01/source/generator.gd")
const Universidad := preload("res://asset-library/buildings/bld-universidad-de-chile-01/source/generator.gd")
const EntelTower := preload("res://asset-library/buildings/bld-entel-tower-01/source/generator.gd")

const SpatialOccupancy := preload("res://scripts/world/spatial_occupancy.gd")
const CivicDistrictBuilder := preload("res://scripts/world/civic_district_builder.gd")
const PlazaDeArmasBuilder := preload("res://scripts/world/plaza_de_armas_builder.gd")
const AndesCordillera := preload("res://scripts/world/andes_cordillera.gd")
const VegetationSystem := preload("res://scripts/world/vegetation_system.gd")
const GeographicDataImporter := preload("res://scripts/world/geographic_data_importer.gd")
const RoadSystem := preload("res://scripts/world/road_system.gd")
const RoadNetworkGenerator := preload("res://scripts/world/road_network_generator.gd")
const SidewalkSystem := preload("res://scripts/world/sidewalk_system.gd")
const IntersectionSystem := preload("res://scripts/world/intersection_system.gd")
const TrafficLightSystem := preload("res://scripts/world/traffic_light_system.gd")
const StreetSignSystem := preload("res://scripts/world/street_sign_system.gd")
const UrbanBlockSystem := preload("res://scripts/world/urban_block_system.gd")
const PedestrianNavigationSystem := preload("res://scripts/world/pedestrian_navigation_system.gd")
const VehicleTrafficSystem := preload("res://scripts/world/vehicle_traffic_system.gd")
const NPCSpawner := preload("res://scripts/world/npc_spawner.gd")
const VehicleSpawner := preload("res://scripts/world/vehicle_spawner.gd")

## Zonas reservadas para plazas cívicas e hitos (excluidas de lotes vacíos y veredas genéricas).
const EXCLUDED_ZONES := [
	[-120.0, 12.0, 68.0, 395.0],   # La Moneda + Plaza de la Constitución + Plaza de la Ciudadanía
	[192.0, 328.0, -385.0, -250.0], # Plaza de Armas
]
## Veredas genéricas: solo Plaza de Armas queda fuera; las manzanas cívicas
## conservan su vereda perimetral y CivicDistrictBuilder pavimenta su interior.
const SIDEWALK_EXCLUDED_ZONES := [
	[192.0, 328.0, -385.0, -250.0],
]
## Palacio de La Moneda: rectángulo mínimo de OSM (relation 394238).
const MONEDA_CENTER := Vector2(-51.774, 235.498)
const MONEDA_SIZE := Vector2(103.128, 112.078)
const MONEDA_ROT := 7.593

var occupancy: SpatialOccupancy
var importer: GeographicDataImporter
var road_system: RoadSystem
var road_generator: RoadNetworkGenerator
var sidewalk_system: SidewalkSystem
var intersection_system: IntersectionSystem
var traffic_lights: TrafficLightSystem
var street_signs: StreetSignSystem
var urban_blocks: UrbanBlockSystem
var ped_nav: PedestrianNavigationSystem
var traffic_system: VehicleTrafficSystem
var npc_spawner: NPCSpawner
var vehicle_spawner: VehicleSpawner
var civic_builder: CivicDistrictBuilder
var plaza_armas_builder: PlazaDeArmasBuilder
var vegetation_system: VegetationSystem

var world_root: Node3D
var player_spawn := Vector3(-62.5, 0.25, 146.0)


func build_world(main_node: Node3D) -> void:
	world_root = Node3D.new()
	world_root.name = "SantiagoCentroWorld"
	main_node.add_child(world_root)

	occupancy = SpatialOccupancy.new()
	importer = GeographicDataImporter.new()
	if not importer.load_cached():
		push_error("[SantiagoWorldManager] Falló la carga de datos geográficos.")
		return

	# 1. Red vial única y superficies base.
	road_system = RoadSystem.new()
	road_system.build_from_osm(importer.roads)

	road_generator = RoadNetworkGenerator.new()
	road_generator.build(world_root, road_system, importer)

	intersection_system = IntersectionSystem.new()
	intersection_system.build(world_root, importer.intersections, road_system)

	urban_blocks = UrbanBlockSystem.new()
	urban_blocks.build(world_root, importer.blocks, importer.sector, EXCLUDED_ZONES)

	sidewalk_system = SidewalkSystem.new()
	sidewalk_system.build(world_root, importer.blocks, SIDEWALK_EXCLUDED_ZONES)

	# 2. Hitos históricos y plazas cívicas (registrados primero en SpatialOccupancy).
	_build_landmarks()
	civic_builder = CivicDistrictBuilder.new()
	civic_builder.medians = (importer.raw_data.get("surfaces", {}) as Dictionary).get("medians", {}).get("top", {})
	civic_builder.build(world_root, importer.blocks, road_system, occupancy)

	plaza_armas_builder = PlazaDeArmasBuilder.new()
	plaza_armas_builder.build(world_root, importer.blocks, road_system, occupancy)

	AndesCordillera.build(world_root)

	# 3. Infraestructura vial y señalética (reservando espacio sin superposiciones).
	traffic_lights = TrafficLightSystem.new()
	traffic_lights.setup(importer.traffic_signals, importer, road_system, occupancy)
	world_root.add_child(traffic_lights)

	street_signs = StreetSignSystem.new()
	street_signs.build(world_root, importer, road_system, intersection_system.intersections, occupancy)

	# 4. Vegetación botánica MultiMesh (última para respetar edificios, postes y señales).
	vegetation_system = VegetationSystem.new()
	vegetation_system.extra_trees = civic_builder.trees + plaza_armas_builder.trees
	vegetation_system.skip_zones = civic_builder.skip_tree_zones + plaza_armas_builder.skip_tree_zones
	vegetation_system.build(world_root, importer, road_system, occupancy)

	ped_nav = PedestrianNavigationSystem.new()
	ped_nav.build(importer.blocks, road_system, importer)

	traffic_system = VehicleTrafficSystem.new()
	traffic_system.setup(road_system, traffic_lights, importer)
	world_root.add_child(traffic_system)

	npc_spawner = NPCSpawner.new()
	vehicle_spawner = VehicleSpawner.new()
	player_spawn = _find_player_spawn()


func _build_landmarks() -> void:
	# Palacio de La Moneda (OSM Relation 394238): centro y ángulo del rectángulo
	# mínimo de su polígono; el frente (+Z local) mira al norte. Ya es una sola
	# malla por material (kit de edificios), no se hornea.
	var moneda := LaMoneda.build()
	moneda.name = "PalacioLaMoneda"
	moneda.position = Vector3(MONEDA_CENTER.x, 0.14, MONEDA_CENTER.y)
	moneda.rotation_degrees.y = 180.0 + MONEDA_ROT
	world_root.add_child(moneda)
	# Huella + pabellones salientes (1,6 m al norte y al sur), con árboles de patio.
	occupancy.register_box("PalacioLaMoneda", MONEDA_CENTER, MONEDA_SIZE + Vector2(0.0, 3.2), MONEDA_ROT, ["Veg_", "GuardiaLaMoneda"])

	# Casa Central Universidad de Chile (Alameda 1058): huella OSM way 25018684
	# (87,9 × 51,2 m, rot 17,29°); fachada (+Z local) al norte,
	# hacia la Alameda. Reja frontal desactivada (caería sobre la vereda/calzada);
	# la estatua de Andrés Bello solo si su punto queda fuera de la calzada.
	# Centroide de área del polígono OSM (el centro del rectángulo mínimo queda
	# 2,5 m al poniente por la forma irregular de la huella).
	var uc_c := Vector2(216.31, 427.554)
	var uc_rot := 17.288
	var uc_front := uc_c + Vector2(-sin(deg_to_rad(180.0 + uc_rot)), -cos(deg_to_rad(180.0 + uc_rot))) * -(25.0 + 5.5)
	var uchile := Universidad.build({"width": 84.0, "depth": 50.0, "fence": false,
			"statue": not road_system.is_on_road(uc_front, 2.0)})
	LP.bake(uchile)
	uchile.name = "UniversidadDeChile"
	uchile.position = Vector3(uc_c.x, 0.14, uc_c.y)
	uchile.rotation_degrees.y = 180.0 + uc_rot
	world_root.add_child(uchile)
	occupancy.register_box("UniversidadDeChile", uc_c, Vector2(84.0, 50.0), uc_rot)

	# Torre Entel (Amunátegui 20): centro de su huella OSM way 462866500
	# (Ø 16,6 m, 127,35 m de alto); el ancho del modelo se ajusta a esa huella.
	var entel := EntelTower.build()
	LP.bake(entel)
	entel.name = "TorreEntel"
	entel.position = Vector3(-257.963, 0.14, 438.192)
	entel.rotation_degrees.y = 15.0
	world_root.add_child(entel)
	occupancy.register_circle("TorreEntel", Vector2(-257.963, 438.192), 8.3)


func populate_actors(main_node: Node3D, player: CharacterBody3D) -> void:
	npc_spawner.spawn_all(main_node, player, ped_nav, player_spawn, occupancy, road_system)
	vehicle_spawner.spawn_all(main_node, road_system, traffic_system, importer, player_spawn, occupancy)


func spawn_rat(main_node: Node3D, player: CharacterBody3D, pos: Vector3, rat_name := "Rata", variant := 0) -> CharacterBody3D:
	return npc_spawner.spawn_rat(main_node, player, pos, rat_name, variant)


func _find_player_spawn() -> Vector3:
	return Vector3(-62.5, 0.25, 146.0)
