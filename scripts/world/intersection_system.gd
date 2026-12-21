extends RefCounted
## IntersectionSystem: indexa las intersecciones reales de la red vial,
## enlaza los segmentos entrantes/salientes y genera parches de asfalto
## en los cruces para unir limpiamente las calzadas.

const LP := preload("res://scripts/lowpoly.gd")
const Ground := preload("res://scripts/world/road_network_generator.gd")

const COL_INTERSECTION := Color("36383d")
const Y_INTERSECTION := 0.024

var intersections: Array = []


func build(parent: Node3D, osm_intersections: Array, road_system: RefCounted) -> void:
	intersections.clear()
	var root := Node3D.new()
	root.name = "Intersections"
	parent.add_child(root)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for ix in osm_intersections:
		var osm_id := int(ix.get("osm_id", 0))
		var seg_ids: Array = road_system.node_to_segments.get(osm_id, [])
		if seg_ids.size() < 2:
			continue
		var pos := Vector3(float(ix.get("x", 0.0)), 0.0, float(ix.get("z", 0.0)))
		var max_w := 7.0
		var has_driveable := false
		for sid in seg_ids:
			var seg: Dictionary = road_system.segments[sid]
			if seg.is_driveable:
				has_driveable = true
				max_w = maxf(max_w, float(seg.width))
		if not has_driveable:
			continue

		var entry := {
			"osm_id": osm_id,
			"position": pos,
			"segment_ids": seg_ids,
			"width": max_w,
			"has_signals": bool(ix.get("traffic_signals", false)),
		}
		intersections.append(entry)

		# Parche del cruce: el cajón exacto donde se encuentran las calzadas,
		# calculado por tools/osm/fetch_santiago_centro.py (recortado de la malla
		# de asfalto: no se apila). Sin ese dato (JSON antiguo), octógono simple.
		if ix.has("pad"):
			Ground.add_indexed(st, ix.pad, Y_INTERSECTION)
		else:
			_add_oct_pad(st, pos, max_w * 0.56, Y_INTERSECTION)

	var mesh := st.commit()
	if mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "IntersectionPads"
		mi.mesh = mesh
		mi.material_override = LP.mat(COL_INTERSECTION, 0.05, 0.95)
		root.add_child(mi)


func _add_oct_pad(st: SurfaceTool, center: Vector3, r: float, y: float) -> void:
	var c := Vector3(center.x, y, center.z)
	var sides := 8
	for i in sides:
		var a0 := float(i) * TAU / float(sides)
		var a1 := float(i + 1) * TAU / float(sides)
		var p0 := Vector3(center.x + cos(a0) * r, y, center.z + sin(a0) * r)
		var p1 := Vector3(center.x + cos(a1) * r, y, center.z + sin(a1) * r)
		st.set_normal(Vector3.UP)
		st.add_vertex(c)
		st.add_vertex(p0)
		st.add_vertex(p1)
