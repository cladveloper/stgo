extends RefCounted
## VegetationSystem: modela las 6 especies arbóreas reales más representativas
## de Santiago (docs/research/SANTIAGO_URBAN_TREES.md) + arbustos, flores y tazas
## de árbol (alcorques), instanciadas vía MultiMeshInstance3D y validadas con
## SpatialOccupancy para cero superposiciones y cero invasiones en calzada.

const VegKit := preload("res://scripts/kit/vegetation_kit.gd")







const COL_SHRUB := Color("3d8239")


## Árboles adicionales con posición real: [{kind, pos: Vector3, scale, inside}]
## (los entrega CivicDistrictBuilder desde OSM). Se validan igual contra calzada
## y SpatialOccupancy en tiempo de construcción.
var extra_trees: Array = []
## Rect2 donde no se ponen árboles de calle del importador (ya cubiertos arriba).
var skip_zones: Array = []


## Cantidad final de instancias por especie (para informes y validación).
var counts := {}


func build(world_root: Node3D, importer: RefCounted, road_system: RefCounted, occupancy: RefCounted) -> void:
	var veg := Node3D.new()
	veg.name = "SantiagoVegetation"
	world_root.add_child(veg)

	var mat := VegKit.material()

	var transforms := {
		"platano": [],
		"quillay": [],
		"liquidambar": [],
		"prunus": [],
		"palma": [],
		"jacaranda": [],
		"shrub": [],
		"flowers": [],
		"alcorque": [],
	}

	var rng := RandomNumberGenerator.new()
	rng.seed = 202612

	# 1. Barrio Cívico: árboles reales de OSM (Plaza de la Constitución, Patio de
	# los Cañones, Plaza de la Ciudadanía, veredas de Morandé y Teatinos) y los
	# naranjos del Patio de los Naranjos, entregados por CivicDistrictBuilder.
	for t in extra_trees:
		var kind: String = t.kind
		var radius := 2.1 if kind == "palma" else (1.4 if float(t.scale) < 0.6 else 2.0)
		if kind == "shrub":
			radius = 0.8
		elif kind == "flowers":
			radius = 0.6
		_try_place(transforms, kind, t.pos, float(t.scale) * rng.randf_range(0.92, 1.08), radius, road_system, occupancy, rng, false)

	# 2. Plaza de Armas: árboles OSM entregados por PlazaDeArmasBuilder (en extra_trees).

	# 5. Bandejón central de la Alameda: lo arbola CivicDistrictBuilder sobre la
	#    plataforma real (MedianPlatforms), en extra_trees.

	# 6. Árboles en veredas de Santiago Centro (distribución fiel al censo urbano con tazas/alcorques).
	var street_species := ["platano", "liquidambar", "quillay", "prunus", "liquidambar", "platano", "prunus", "jacaranda"]
	var osm_trees: Array = importer.trees
	var step := maxi(1, int(osm_trees.size() / 200))
	var idx := 0
	for i in range(0, osm_trees.size(), step):
		var t: Dictionary = osm_trees[i]
		var pos := Vector3(float(t.get("x", 0.0)), 0.14, float(t.get("z", 0.0)))
		if not importer.is_inside_sector(pos, 10.0):
			continue
		if _in_skip_zone(Vector2(pos.x, pos.z)):
			continue
		var kind: String = street_species[idx % street_species.size()]
		_try_place(transforms, kind, pos, rng.randf_range(0.85, 1.12), 1.9, road_system, occupancy, rng, true)
		idx += 1

	for key in transforms:
		counts[key] = (transforms[key] as Array).size()
	_commit_multimesh(veg, "PlatanoOriental", VegKit.platano(), transforms["platano"], mat, true)
	_commit_multimesh(veg, "Quillay", VegKit.quillay(), transforms["quillay"], mat, true)
	_commit_multimesh(veg, "Liquidambar", VegKit.liquidambar(), transforms["liquidambar"], mat, true)
	_commit_multimesh(veg, "CirueloPrunus", VegKit.prunus(), transforms["prunus"], mat, true)
	_commit_multimesh(veg, "PalmaChilena", VegKit.palma(), transforms["palma"], mat, true)
	_commit_multimesh(veg, "Jacaranda", VegKit.jacaranda(), transforms["jacaranda"], mat, true)
	_commit_multimesh(veg, "Arbustos", VegKit.shrub(), transforms["shrub"], mat, false)
	_commit_multimesh(veg, "Flores", VegKit.flowers(), transforms["flowers"], mat, false)
	_commit_multimesh(veg, "Alcorques", VegKit.alcorque(), transforms["alcorque"], mat, false)


func _in_skip_zone(p: Vector2) -> bool:
	for r: Rect2 in skip_zones:
		if r.has_point(p):
			return true
	return false


func _try_place(transforms: Dictionary, kind: String, pos: Vector3, sc: float, radius: float, road_system: RefCounted, occupancy: RefCounted, rng: RandomNumberGenerator, with_pit: bool) -> void:
	var p2 := Vector2(pos.x, pos.z)
	if occupancy != null:
		var res: Variant = occupancy.try_reserve_circle("Veg_" + kind, p2, radius, road_system, 1.1, true, 3.0)
		if res == null:
			return
		p2 = res
	elif road_system != null and road_system.is_on_road(p2, radius + 1.0):
		return

	var final_pos := Vector3(p2.x, pos.y, p2.y)
	var yaw := rng.randf_range(0.0, TAU)
	transforms[kind].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), final_pos))
	if with_pit:
		transforms["alcorque"].append(Transform3D(Basis(Vector3.UP, yaw), Vector3(p2.x, 0.145, p2.y)))


func _commit_multimesh(parent: Node3D, node_name: String, mesh: Mesh, xforms: Array, mat: Material, shadows: bool) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
