extends RefCounted
## Helpers para construir geometría low poly con el shader facetado.

const FLAT_SHADER := preload("res://shaders/lowpoly.gdshader")

static var _cache := {}


static func mat(color: Color, jitter := 0.07, cell := 1.6) -> ShaderMaterial:
	var key := "%s|%s|%s" % [color.to_html(), jitter, cell]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = FLAT_SHADER
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("jitter", jitter)
	m.set_shader_parameter("cell_size", cell)
	_cache[key] = m
	return m


static func mesh(parent: Node3D, m: Mesh, pos: Vector3, material: Material,
		rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material,
		rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(parent, m, pos, material, rot_deg)


static func cylinder(parent: Node3D, r_top: float, r_bottom: float, height: float,
		segments: int, pos: Vector3, material: Material, rot_deg := Vector3.ZERO,
		scl := Vector3.ONE) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 0
	return mesh(parent, m, pos, material, rot_deg, scl)


static func sphere(parent: Node3D, radius: float, segments: int, rings: int, pos: Vector3,
		material: Material, scl := Vector3.ONE, hemisphere := false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius if hemisphere else radius * 2.0
	m.radial_segments = segments
	m.rings = rings
	m.is_hemisphere = hemisphere
	return mesh(parent, m, pos, material, Vector3.ZERO, scl)


static func prism(parent: Node3D, size: Vector3, pos: Vector3, material: Material,
		rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	return mesh(parent, m, pos, material, rot_deg)


static func solid_box(parent: Node3D, size: Vector3, pos: Vector3, rot_y_deg := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	parent.add_child(body)
	return body


## Parámetros de generadores: aceptan Vector3 o [x, y, z] (JSON).
static func v3(v, fallback := Vector3.ZERO) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and v.size() == 3:
		return Vector3(v[0], v[1], v[2])
	return fallback


## Acepta Color o "#rrggbb" (JSON).
static func col(v, fallback := Color.WHITE) -> Color:
	if v is Color:
		return v
	if v is String:
		return Color(v)
	return fallback


## Fusiona todas las MeshInstance3D estáticas de un asset en una sola, con una
## superficie por material (1 draw call por material en vez de 1 por pieza).
## Conserva colisiones y nodos no visuales; ignora mallas con skin.
## SurfaceTool.append_from transforma y copia en C++: costo de carga mínimo.
static func bake(root: Node3D) -> Node3D:
	var tools := {} # material -> SurfaceTool
	var originals := []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin != null:
			continue
		var xf: Transform3D = mi.transform
		var p: Node = mi.get_parent()
		while p != root:
			xf = p.transform * xf
			p = p.get_parent()
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(s)
			if not tools.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.set_material(mat)
				tools[mat] = st
			tools[mat].append_from(mi.mesh, s, xf)
		originals.append(mi)
	if originals.size() <= 1:
		return root

	var mesh := ArrayMesh.new()
	for mat in tools:
		tools[mat].commit(mesh)
	for mi in originals:
		mi.get_parent().remove_child(mi)
		mi.free()
	var baked := MeshInstance3D.new()
	baked.name = "Baked"
	baked.mesh = mesh
	root.add_child(baked)
	return root
