extends PrimitiveMesh
## PrimitiveMesh a partir de arrays ya calculados (vértices, normales, UV,
## índices). Permite pasar mallas propias (p. ej. el parche de la cara con UV)
## por Rig.part / Rig.skinned_mesh, que solo aceptan PrimitiveMesh.

@export var vertices := PackedVector3Array()
@export var normals := PackedVector3Array()
@export var uvs := PackedVector2Array()
@export var indices := PackedInt32Array()


func _create_mesh_array() -> Array:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vertices
	arr[Mesh.ARRAY_NORMAL] = normals
	if uvs.size() == vertices.size():
		arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	return arr
