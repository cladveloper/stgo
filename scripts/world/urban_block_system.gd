extends RefCounted
## UrbanBlockSystem: implementa la jerarquía estructurada
## World -> District -> Block -> Lot -> Building.
## Mantiene las manzanas no ocupadas por plazas/hitos como lotes vacíos listos
## para futura construcción, sin superponer suelo sobre plazas cívicas.

const LP := preload("res://scripts/lowpoly.gd")
const Ground := preload("res://scripts/world/road_network_generator.gd")

const COL_LOT_GROUND := Color("848688")
## Capa de diseños de pavimento (0.145): el lote es el interior de la manzana,
## comparte borde (no área) con el anillo de vereda a 0.14 y, al tener otro
## color, no queda coplanar con él.
const LOT_Y := 0.145

## Huecos del suelo (pozos): el lote no se dibuja sobre ellos.
var ground_holes: Array = Ground.DEFAULT_GROUND_HOLES

var district_node: Node3D
var blocks_data: Array = []


func build(parent: Node3D, osm_blocks: Array, sector_meta: Dictionary, excluded_centers: Array = []) -> void:
	blocks_data.clear()
	district_node = Node3D.new()
	district_node.name = "District_SantiagoCentro"
	district_node.set_meta("sector_id", sector_meta.get("id", "sector-01-santiago-centro"))
	district_node.set_meta("sector_name", sector_meta.get("name", "Santiago Centro"))
	parent.add_child(district_node)

	var st_lots := SurfaceTool.new()
	st_lots.begin(Mesh.PRIMITIVE_TRIANGLES)

	for blk in osm_blocks:
		var lot_poly: Array = blk.get("lot_polygon", [])
		if lot_poly.size() < 3:
			continue
		var center_arr: Array = blk.get("center", [0.0, 0.0])
		var cx := float(center_arr[0])
		var cz := float(center_arr[1])

		var block_node := Node3D.new()
		block_node.name = str(blk.get("id", "blk-stgo"))
		block_node.set_meta("district", blk.get("district", "santiago-centro-sector-01"))
		block_node.set_meta("area_m2", float(blk.get("area_m2", 0.0)))
		block_node.set_meta("dimensions", blk.get("dimensions", [0.0, 0.0]))
		block_node.set_meta("boundary_polygon", blk.get("boundary_polygon", []))
		block_node.set_meta("access_points", blk.get("access_points", []))
		district_node.add_child(block_node)

		var lot_node := Node3D.new()
		lot_node.name = "Lot_Main"
		lot_node.position = Vector3(cx, LOT_Y, cz)
		lot_node.set_meta("ground_surface", "compacted_urban_lot")
		lot_node.set_meta("future_building_coords", [cx, LOT_Y, cz])
		lot_node.set_meta("buildings", [])
		block_node.add_child(lot_node)

		if not _is_excluded(Vector2(cx, cz), excluded_centers):
			var ground: Dictionary = blk.get("ground", {})
			if ground.has("lot"):
				Ground.add_indexed(st_lots, ground.lot, LOT_Y, null, ground_holes)
			else:
				_triangulate_lot(st_lots, lot_poly)
		blocks_data.append(blk)

	var lots_mesh := st_lots.commit()
	if lots_mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "EmptyUrbanLots"
		mi.mesh = lots_mesh
		mi.material_override = LP.mat(COL_LOT_GROUND, 0.06, 0.96)
		district_node.add_child(mi)


func _is_excluded(c: Vector2, excluded_centers: Array) -> bool:
	for ex in excluded_centers:
		var r: Array = ex
		if c.x >= float(r[0]) and c.x <= float(r[1]) and c.y >= float(r[2]) and c.y <= float(r[3]):
			return true
	return false


func _triangulate_lot(st: SurfaceTool, poly: Array) -> void:
	var pts2 := PackedVector2Array()
	for p in poly:
		pts2.append(Vector2(float(p[0]), float(p[1])))
	var indices := Geometry2D.triangulate_polygon(pts2)
	if indices.is_empty():
		return
	var i := 0
	while i + 2 < indices.size():
		var a := pts2[indices[i]]
		var b := pts2[indices[i + 1]]
		var c := pts2[indices[i + 2]]
		Ground.tri_up(st, Vector3(a.x, LOT_Y, a.y), Vector3(b.x, LOT_Y, b.y), Vector3(c.x, LOT_Y, c.y))
		i += 3
