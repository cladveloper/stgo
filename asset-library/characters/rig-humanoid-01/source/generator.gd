extends RefCounted
## Rig humanoide low poly compartido por todos los personajes.
## - Esqueleto con nombres de SkeletonProfileHumanoid de Godot (permite retarget).
## - Pose de reposo: de pie, brazos colgando, mirando a +Z (izquierda del personaje = +X).
## - Pivote en el suelo entre los pies.
## - skinned_mesh(): fusiona piezas en una malla con skinning, una superficie por
##   material. Cada pieza va rígida a un hueso o, si trae "ring_bones", con pesos
##   mezclados por anillo (extremidades continuas que doblan en codo y rodilla).
## build() devuelve un maniquí para previsualizar el rig y las animaciones.

const LP := preload("res://scripts/lowpoly.gd")

const SKELETON_NAME := "Skeleton3D"

## [hueso, padre, posición global en reposo]
const BONES := [
	["Root", "", Vector3(0, 0, 0)],
	["Hips", "Root", Vector3(0, 0.92, 0)],
	["Spine", "Hips", Vector3(0, 1.04, 0)],
	["Chest", "Spine", Vector3(0, 1.22, 0)],
	["Neck", "Chest", Vector3(0, 1.46, 0)],
	["Head", "Neck", Vector3(0, 1.53, 0)],
	["LeftUpperArm", "Chest", Vector3(0.25, 1.39, 0)],
	["LeftLowerArm", "LeftUpperArm", Vector3(0.27, 1.11, 0)],
	["LeftHand", "LeftLowerArm", Vector3(0.285, 0.87, 0)],
	["RightUpperArm", "Chest", Vector3(-0.25, 1.39, 0)],
	["RightLowerArm", "RightUpperArm", Vector3(-0.27, 1.11, 0)],
	["RightHand", "RightLowerArm", Vector3(-0.285, 0.87, 0)],
	["LeftUpperLeg", "Hips", Vector3(0.11, 0.88, 0)],
	["LeftLowerLeg", "LeftUpperLeg", Vector3(0.11, 0.48, 0)],
	["LeftFoot", "LeftLowerLeg", Vector3(0.11, 0.09, 0)],
	["RightUpperLeg", "Hips", Vector3(-0.11, 0.88, 0)],
	["RightLowerLeg", "RightUpperLeg", Vector3(-0.11, 0.48, 0)],
	["RightFoot", "RightLowerLeg", Vector3(-0.11, 0.09, 0)],
]


static func build_skeleton() -> Skeleton3D:
	var skel := Skeleton3D.new()
	skel.name = SKELETON_NAME
	var global := {}
	for b in BONES:
		var idx := skel.add_bone(b[0])
		global[b[0]] = b[2]
		var parent_pos := Vector3.ZERO
		if b[1] != "":
			skel.set_bone_parent(idx, skel.find_bone(b[1]))
			parent_pos = global[b[1]]
		skel.set_bone_rest(idx, Transform3D(Basis.IDENTITY, b[2] - parent_pos))
	skel.reset_bone_poses()
	return skel


## Posición global en reposo de un hueso.
static func rest_position(bone: String) -> Vector3:
	for b in BONES:
		if b[0] == bone:
			return b[2]
	return Vector3.ZERO


## Pieza rígida para skinned_mesh(): primitiva + hueso + transformación global en reposo.
static func part(mesh: PrimitiveMesh, bone: String, pos: Vector3, material: Material,
		scl := Vector3.ONE, rot_deg := Vector3.ZERO) -> Dictionary:
	var basis := Basis.from_euler(rot_deg * PI / 180.0).scaled(scl)
	return {"mesh": mesh, "bone": bone, "xform": Transform3D(basis, pos), "material": material}


## Fusiona piezas en una MeshInstance3D con skinning (hija del esqueleto).
static func skinned_mesh(skel: Skeleton3D, parts: Array) -> MeshInstance3D:
	var groups := {} # material -> arrays acumulados
	var order := []
	for p in parts:
		var bone_idx := skel.find_bone(p.bone)
		assert(bone_idx >= 0, "hueso desconocido: %s" % p.bone)
		if not groups.has(p.material):
			# Arrays normales (referencia); se convierten a Packed* al final.
			groups[p.material] = {"v": [], "n": [], "c": [], "uv": [], "b": [], "w": [], "i": []}
			order.append(p.material)
		var g: Dictionary = groups[p.material]
		var arrays: Array = p.mesh.get_mesh_arrays()
		var xf: Transform3D = p.xform
		var normal_basis := xf.basis.inverse().transposed()
		var base: int = g.v.size()
		# Pesos: rígido al hueso de la pieza, o mezclados por anillo si la pieza trae
		# "ring_bones" (un hueso o [huesoA, huesoB, peso de B] por anillo del loft;
		# el loft deja el índice de anillo de cada vértice en UV2.x).
		var ring_bones: Array = p.get("ring_bones", [])
		var uv2 = arrays[Mesh.ARRAY_TEX_UV2]
		var by_ring := not ring_bones.is_empty() and uv2 is PackedVector2Array
		var vi := 0
		for v in arrays[Mesh.ARRAY_VERTEX]:
			g.v.append(xf * v)
			var rb = ring_bones[clampi(int(uv2[vi].x), 0, ring_bones.size() - 1)] if by_ring else null
			if rb is Array:
				g.b.append_array([skel.find_bone(rb[0]), skel.find_bone(rb[1]), 0, 0])
				g.w.append_array([1.0 - float(rb[2]), float(rb[2]), 0.0, 0.0])
			else:
				g.b.append_array([skel.find_bone(rb) if rb is String else bone_idx, 0, 0, 0])
				g.w.append_array([1.0, 0.0, 0.0, 0.0])
			vi += 1
		for n in arrays[Mesh.ARRAY_NORMAL]:
			g.n.append((normal_basis * n).normalized())
		# Color de vértice (oclusión horneada de mesh_kit); blanco si la pieza no trae.
		var cols = arrays[Mesh.ARRAY_COLOR]
		if cols is PackedColorArray and cols.size() == arrays[Mesh.ARRAY_VERTEX].size():
			g.c.append_array(Array(cols))
		else:
			for k in arrays[Mesh.ARRAY_VERTEX].size():
				g.c.append(Color.WHITE)
		# UV (caras pintadas en textura); cero si la pieza no trae.
		var uvs = arrays[Mesh.ARRAY_TEX_UV]
		if uvs is PackedVector2Array and uvs.size() == arrays[Mesh.ARRAY_VERTEX].size():
			g.uv.append_array(Array(uvs))
		else:
			for k in arrays[Mesh.ARRAY_VERTEX].size():
				g.uv.append(Vector2.ZERO)
		for i in arrays[Mesh.ARRAY_INDEX]:
			g.i.append(base + i)

	var mesh := ArrayMesh.new()
	for m in order:
		var g: Dictionary = groups[m]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array(g.v)
		arr[Mesh.ARRAY_NORMAL] = PackedVector3Array(g.n)
		arr[Mesh.ARRAY_COLOR] = PackedColorArray(g.c)
		arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array(g.uv)
		arr[Mesh.ARRAY_BONES] = PackedInt32Array(g.b)
		arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(g.w)
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array(g.i)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)

	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh
	mi.skin = skel.create_skin_from_rest_transforms()
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


static func cyl(r_top: float, r_bottom: float, height: float, segments: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 0
	return m


static func sph(radius: float, segments: int, rings: int) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = rings
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


## Maniquí: un segmento por hueso para revisar el rig y las animaciones.
static func build(_params := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "HumanoidRig"
	var skel := build_skeleton()
	root.add_child(skel)
	var body := LP.mat(Color("9aa1ad"), 0.03, 0.3)
	var joint := LP.mat(Color("e8b75c"), 0.0)
	var parts := []
	var children := {}
	for b in BONES:
		if b[1] != "":
			children[b[1]] = children.get(b[1], []) + [b[0]]
	for b in BONES:
		if b[0] == "Root":
			continue
		var from: Vector3 = b[2]
		parts.append(part(sph(0.045, 6, 3), b[0], from, joint))
		for c in children.get(b[0], []):
			var to := rest_position(c)
			if b[0] == "Hips" and c != "Spine":
				continue
			var seg := to - from
			var mid := (from + to) * 0.5
			var thick := 0.09 if b[0] in ["Hips", "Spine", "Chest"] else 0.06
			var basis := Basis.looking_at(seg.normalized(), Vector3.FORWARD if absf(seg.normalized().y) > 0.9 else Vector3.UP)
			parts.append({"mesh": box(Vector3(thick, thick, seg.length())), "bone": b[0],
					"xform": Transform3D(basis, mid), "material": body})
	parts.append(part(sph(0.17, 8, 5), "Head", Vector3(0, 1.7, 0), body))
	parts.append(part(box(Vector3(0.36, 0.12, 0.2)), "Hips", Vector3(0, 0.9, 0), body))
	for s in [1, -1]:
		parts.append(part(box(Vector3(0.12, 0.08, 0.24)), "LeftFoot" if s > 0 else "RightFoot",
				Vector3(0.11 * s, 0.04, 0.05), body))
	skinned_mesh(skel, parts)
	return root
