extends RefCounted
## AndesCordillera: genera la Cordillera de los Andes nevada en el horizonte este
## (+X) de Santiago Centro en una sola malla low-poly pintada por vértice
## (roca andina azulada abajo y cumbres nevadas blancas arriba).

const COL_ROCK_LOW := Color("4e607c")
const COL_ROCK_MID := Color("6e819e")
const COL_SNOW := Color("f0f5fc")


static func build(parent: Node3D) -> void:
	var cols := 6
	var rows := 36
	var x0 := 820.0
	var x1 := 1380.0
	var z0 := -1600.0
	var z1 := 1600.0

	var heights := []
	for iz in rows + 1:
		var row_h := []
		var tz := float(iz) / float(rows)
		var z := lerpf(z0, z1, tz)
		for ix in cols + 1:
			var tx := float(ix) / float(cols)
			var h := 0.0
			if ix > 0 and ix < cols:
				var ridge := sin(tx * PI)
				var peaks := 0.55 + 0.45 * sin(z * 0.0045 + 0.7) * cos(z * 0.0021 - 0.3)
				var detail := 0.18 * sin(z * 0.013 + float(ix) * 1.9)
				h = maxf(18.0, (240.0 + 210.0 * peaks + 90.0 * detail) * ridge)
			row_h.append(h)
		heights.append(row_h)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for iz in rows:
		var z_a := lerpf(z0, z1, float(iz) / float(rows))
		var z_b := lerpf(z0, z1, float(iz + 1) / float(rows))
		for ix in cols:
			var x_a := lerpf(x0, x1, float(ix) / float(cols))
			var x_b := lerpf(x0, x1, float(ix + 1) / float(cols))

			var p00 := Vector3(x_a, heights[iz][ix], z_a)
			var p10 := Vector3(x_b, heights[iz][ix + 1], z_a)
			var p11 := Vector3(x_b, heights[iz + 1][ix + 1], z_b)
			var p01 := Vector3(x_a, heights[iz + 1][ix], z_b)

			_tri(st, p00, p10, p11)
			_tri(st, p00, p11, p01)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "CordilleraAndes"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.92
	mat.metallic = 0.0
	mi.material_override = mat
	parent.add_child(mi)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		st.set_color(_color_for_height(v.y))
		st.add_vertex(v)


static func _color_for_height(y: float) -> Color:
	if y >= 210.0:
		return COL_SNOW
	if y >= 150.0:
		return COL_ROCK_MID.lerp(COL_SNOW, (y - 150.0) / 60.0)
	return COL_ROCK_LOW.lerp(COL_ROCK_MID, clampf(y / 150.0, 0.0, 1.0))
