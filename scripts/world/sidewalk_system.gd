extends RefCounted
## SidewalkSystem: genera las veredas auténticas de Santiago Centro (y = 0.14 m)
## usando el polígono exacto por ancho de calle (`sidewalk_polygon`), con grilla
## de baldosas santiaguinas, soleras de hormigón, esquinas amarillas (prohibido
## estacionar) y colisiones poligonales exactas (sin AABB desbordando en calles).

const LP := preload("res://scripts/lowpoly.gd")
const Ground := preload("res://scripts/world/road_network_generator.gd")

## Granito gris santiaguino: mismo tono que explanadas y paseos.
const COL_SIDEWALK := Color("b4b0a8")
const COL_TILE_JOINT := Color("9c9890")
const COL_CURB := Color("827f79")
const COL_CURB_YELLOW := Color("e2b629")
const SIDEWALK_Y := 0.14
const JOINT_Y := 0.145
## Tope de solera en la capa de diseños de pavimento: no comparte nivel con la vereda.
const CURB_TOP_Y := 0.145
const JOINT_WIDTH := 0.06


## Huecos del suelo (pozos): la vereda, el lote y su colisión se recortan ahí,
## igual que el plano base. Misma lista que RoadNetworkGenerator.ground_holes.
var ground_holes: Array = Ground.DEFAULT_GROUND_HOLES


func build(parent: Node3D, blocks: Array, excluded_centers: Array = []) -> void:
	var root := Node3D.new()
	root.name = "Sidewalks"
	parent.add_child(root)

	var st_walk := SurfaceTool.new()
	st_walk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_joints := SurfaceTool.new()
	st_joints.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_curb := SurfaceTool.new()
	st_curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_yellow := SurfaceTool.new()
	st_yellow.begin(Mesh.PRIMITIVE_TRIANGLES)

	var body := StaticBody3D.new()
	body.name = "SidewalkCollisions"
	root.add_child(body)
	var col_faces := PackedVector3Array()

	for blk in blocks:
		var c_arr: Array = blk.get("center", [0.0, 0.0])
		if _is_excluded(Vector2(float(c_arr[0]), float(c_arr[1])), excluded_centers):
			continue
		# Suelo precalculado (partición plana): anillo de vereda, tope y cara de
		# solera, esquinas amarillas y juntas. El lote lo dibuja UrbanBlockSystem
		# o el constructor de la plaza; aquí solo se suma a la colisión.
		var ground: Dictionary = blk.get("ground", {})
		if not ground.is_empty():
			Ground.add_indexed(st_walk, ground.get("sidewalk", {}), SIDEWALK_Y, col_faces, ground_holes)
			Ground.add_indexed(st_curb, ground.get("curb_top", {}), CURB_TOP_Y, col_faces)
			Ground.add_indexed(st_yellow, ground.get("curb_top_yellow", {}), CURB_TOP_Y, col_faces)
			Ground.add_curb_faces(st_curb, ground.get("curb_faces", []), CURB_TOP_Y)
			Ground.add_curb_faces(st_yellow, ground.get("curb_faces_yellow", []), CURB_TOP_Y)
			Ground.add_lines(st_joints, ground.get("joints", []), JOINT_Y, 4, JOINT_WIDTH)
			Ground.add_indexed(Ground._new_st(), ground.get("lot", {}), SIDEWALK_Y, col_faces, ground_holes)
			continue

		# Respaldo (JSON antiguo sin `ground`): anillo por aristas.
		var walk_outer: Array = blk.get("sidewalk_polygon", [])
		var inner: Array = blk.get("lot_polygon", [])
		if walk_outer.size() < 3 or inner.size() < 3 or walk_outer.size() != inner.size():
			continue

		_add_sidewalk_ring(st_walk, st_joints, st_curb, st_yellow, walk_outer, inner)
		_append_polygon_collision(col_faces, walk_outer)

	_commit(root, "SidewalkMeshes", st_walk, LP.mat(COL_SIDEWALK, 0.07, 0.92))
	_commit(root, "SidewalkTileJoints", st_joints, LP.mat(COL_TILE_JOINT, 0.05, 0.95))
	_commit(root, "CurbMeshes", st_curb, LP.mat(COL_CURB, 0.08, 0.95))
	_commit(root, "YellowCornerCurbs", st_yellow, LP.mat(COL_CURB_YELLOW, 0.05, 0.85))

	if not col_faces.is_empty():
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(col_faces)
		cs.shape = shape
		body.add_child(cs)


func _is_excluded(c: Vector2, excluded_centers: Array) -> bool:
	for ex in excluded_centers:
		var rect: Array = ex # [min_x, max_x, min_z, max_z]
		if c.x >= float(rect[0]) and c.x <= float(rect[1]) and c.y >= float(rect[2]) and c.y <= float(rect[3]):
			return true
	return false


func _add_sidewalk_ring(st_walk: SurfaceTool, st_joints: SurfaceTool, st_curb: SurfaceTool, st_yellow: SurfaceTool, outer: Array, inner: Array) -> void:
	var n := outer.size()
	for i in n:
		var j := (i + 1) % n
		var o0 := Vector2(float(outer[i][0]), float(outer[i][1]))
		var o1 := Vector2(float(outer[j][0]), float(outer[j][1]))
		var i0 := Vector2(float(inner[i][0]), float(inner[i][1]))
		var i1 := Vector2(float(inner[j][0]), float(inner[j][1]))

		var edge := o1 - o0
		var edge_len := edge.length()
		if edge_len < 0.4:
			continue

		# Superficie superior de la vereda.
		_quad_up(
			st_walk,
			Vector3(o0.x, SIDEWALK_Y, o0.y),
			Vector3(o1.x, SIDEWALK_Y, o1.y),
			Vector3(i1.x, SIDEWALK_Y, i1.y),
			Vector3(i0.x, SIDEWALK_Y, i0.y)
		)

		# Juntas de baldosas santiaguinas cada ~2.4 m a lo largo de la vereda.
		var tile_step := 2.4
		var count := int(edge_len / tile_step)
		for k in range(1, count):
			var t := float(k) / float(count)
			var pa := o0.lerp(o1, t)
			var pb := i0.lerp(i1, t)
			_thin_strip_up(st_joints, pa, pb, 0.06, SIDEWALK_Y + 0.005)
		# Junta longitudinal media de la vereda.
		_thin_strip_up(st_joints, o0.lerp(i0, 0.5), o1.lerp(i1, 0.5), 0.06, SIDEWALK_Y + 0.005)

		# Solera exterior (con esquinas pintadas de amarillo en los primeros/últimos 4.5 m).
		var dir := edge / edge_len
		var out_n := Vector2(dir.y, -dir.x)
		var yellow_len := minf(4.5, edge_len * 0.28)
		if edge_len > 10.0:
			var p_a := o0 + dir * yellow_len
			var p_b := o1 - dir * yellow_len
			_curb_segment(st_yellow, o0, p_a, out_n)
			_curb_segment(st_curb, p_a, p_b, out_n)
			_curb_segment(st_yellow, p_b, o1, out_n)
		else:
			_curb_segment(st_curb, o0, o1, out_n)


func _curb_segment(st: SurfaceTool, a: Vector2, b: Vector2, out_n: Vector2) -> void:
	var nrm := Vector3(out_n.x, 0.0, out_n.y)
	var v0 := Vector3(a.x, 0.0, a.y)
	var v1 := Vector3(b.x, 0.0, b.y)
	var v2 := Vector3(b.x, SIDEWALK_Y, b.y)
	var v3 := Vector3(a.x, SIDEWALK_Y, a.y)
	st.set_normal(nrm)
	st.add_vertex(v0)
	st.add_vertex(v2)
	st.add_vertex(v1)
	st.set_normal(nrm)
	st.add_vertex(v0)
	st.add_vertex(v3)
	st.add_vertex(v2)
	# Tope angosto de la solera (0.22 m) para destacar la solera amarilla desde arriba.
	var in_n := -out_n * 0.22
	_quad_up(
		st,
		Vector3(a.x, SIDEWALK_Y + 0.003, a.y),
		Vector3(b.x, SIDEWALK_Y + 0.003, b.y),
		Vector3(b.x + in_n.x, SIDEWALK_Y + 0.003, b.y + in_n.y),
		Vector3(a.x + in_n.x, SIDEWALK_Y + 0.003, a.y + in_n.y)
	)


func _append_polygon_collision(faces: PackedVector3Array, poly: Array) -> void:
	var pts2 := PackedVector2Array()
	for p in poly:
		pts2.append(Vector2(float(p[0]), float(p[1])))
	var idx := Geometry2D.triangulate_polygon(pts2)
	var k := 0
	while k + 2 < idx.size():
		var a := pts2[idx[k]]
		var b := pts2[idx[k + 1]]
		var c := pts2[idx[k + 2]]
		faces.append(Vector3(a.x, SIDEWALK_Y, a.y))
		faces.append(Vector3(b.x, SIDEWALK_Y, b.y))
		faces.append(Vector3(c.x, SIDEWALK_Y, c.y))
		k += 3


func _thin_strip_up(st: SurfaceTool, a: Vector2, b: Vector2, thick: float, y: float) -> void:
	var d := b - a
	if d.length_squared() < 0.01:
		return
	var n := Vector2(-d.y, d.x).normalized() * (thick * 0.5)
	_quad_up(
		st,
		Vector3(a.x - n.x, y, a.y - n.y),
		Vector3(a.x + n.x, y, a.y + n.y),
		Vector3(b.x + n.x, y, b.y + n.y),
		Vector3(b.x - n.x, y, b.y - n.y)
	)


## Cuadrilátero horizontal visible desde arriba, sea cual sea el giro de sus
## vértices (Godot descarta las caras antihorarias con cull_back).
func _quad_up(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	_tri_up(st, v0, v1, v2)
	_tri_up(st, v0, v2, v3)


func _tri_up(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var flip := (b - a).cross(c - a).y > 0.0
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.add_vertex(c if flip else b)
	st.add_vertex(b if flip else c)


func _commit(parent: Node3D, node_name: String, st: SurfaceTool, mat: Material) -> void:
	var m := st.commit()
	if m.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = m
	mi.material_override = mat
	parent.add_child(mi)
