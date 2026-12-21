extends RefCounted
## ChileanFlag: genera banderas chilenas (cuartel azul con estrella blanca de
## 5 puntas, franja blanca y franja roja) con malla subdividida y shader de viento
## reutilizable (fija al mástil, más movimiento en el borde libre).

const WIND_SHADER := preload("res://shaders/flag_wind.gdshader")
const LP := preload("res://scripts/lowpoly.gd")

const COL_BLUE := Color("0039a6")
const COL_WHITE := Color("f7f7f5")
const COL_RED := Color("d52b1e")
const COL_POLE := Color("2b2f36")


static func build_flagpole(pole_height: float, flag_w: float, flag_h: float, is_giant := false, phase := 0.0) -> Node3D:
	var root := Node3D.new()
	var pole_r := 0.28 if is_giant else 0.08
	LP.cylinder(root, pole_r * 0.72, pole_r, pole_height, 8, Vector3(0, pole_height * 0.5, 0), LP.mat(COL_POLE, 0.3, 0.5))
	# Remate superior del mástil.
	LP.sphere(root, pole_r * 1.25, 6, 3, Vector3(0, pole_height + pole_r * 0.8, 0), LP.mat(Color("c9a449"), 0.4, 0.4))

	var flag := build_flag_mesh(flag_w, flag_h, is_giant, phase)
	flag.position = Vector3(pole_r * 0.8, pole_height - flag_h * 0.55, 0.0)
	root.add_child(flag)
	return root


static func build_flag_mesh(width: float, height: float, is_giant := false, phase := 0.0) -> Node3D:
	var cols := 24 if is_giant else 12
	var rows := 12 if is_giant else 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for iy in rows:
		for ix in cols:
			var u0 := float(ix) / float(cols)
			var u1 := float(ix + 1) / float(cols)
			var v0 := float(iy) / float(rows)
			var v1 := float(iy + 1) / float(rows)
			var uc := (u0 + u1) * 0.5
			var vc := (v0 + v1) * 0.5
			var col := _sample_chile_flag(uc, vc)

			var p00 := Vector3(u0 * width, (0.5 - v0) * height, 0.0)
			var p10 := Vector3(u1 * width, (0.5 - v0) * height, 0.0)
			var p11 := Vector3(u1 * width, (0.5 - v1) * height, 0.0)
			var p01 := Vector3(u0 * width, (0.5 - v1) * height, 0.0)

			st.set_color(col)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(col)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_color(col)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_color(col)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_color(col)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_color(col)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

	var holder := Node3D.new()
	holder.name = "ChileanFlagMesh"
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = WIND_SHADER
	mat.set_shader_parameter("wind_speed", 1.55 if is_giant else 3.4)
	mat.set_shader_parameter("wind_strength", width * (0.09 if is_giant else 0.14))
	mat.set_shader_parameter("wave_freq", 3.6 if is_giant else 4.8)
	mat.set_shader_parameter("phase_offset", phase)
	mi.material_override = mat
	holder.add_child(mi)

	# Añadir estrella blanca nítida como nodo hermano (no hijo de MeshInstance3D) para compatibilidad con LP.bake.
	_add_star_decal(holder, mat, width, height)
	return holder


static func _sample_chile_flag(u: float, v: float) -> Color:
	# Proporción oficial 3:2 -> cantón azul es 1/3 del ancho y 1/2 del alto.
	if v > 0.5:
		return COL_RED
	if u < 0.3333:
		return COL_BLUE
	return COL_WHITE


static func _add_star_decal(holder: Node3D, mat: Material, width: float, height: float) -> void:
	# Estrella de 5 puntas en el centro del cantón azul (u = 1/6, v = 1/4).
	var cx := width * (1.0 / 6.0)
	var cy := height * 0.25
	var r_out := height * 0.125
	var r_in := r_out * 0.382
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(cx, cy, 0.0)
	for i in 10:
		var a0 := -PI * 0.5 + float(i) * PI / 5.0
		var a1 := -PI * 0.5 + float(i + 1) * PI / 5.0
		var rad0 := r_out if i % 2 == 0 else r_in
		var rad1 := r_in if i % 2 == 0 else r_out
		var p0 := Vector3(cx + cos(a0) * rad0, cy - sin(a0) * rad0, 0.0)
		var p1 := Vector3(cx + cos(a1) * rad1, cy - sin(a1) * rad1, 0.0)
		for z_off in [-0.02, 0.02]:
			var nrm := Vector3.BACK if z_off > 0 else Vector3.FORWARD
			# Cara trasera con el orden invertido: su normal apunta hacia atrás.
			for pt in ([c, p0, p1] if z_off > 0 else [c, p1, p0]):
				st.set_color(COL_WHITE)
				st.set_normal(nrm)
				st.set_uv(Vector2(pt.x / width, 0.5 - pt.y / height))
				st.add_vertex(pt + Vector3(0, 0, z_off))

	var star_mi := MeshInstance3D.new()
	star_mi.mesh = st.commit()
	star_mi.material_override = mat
	holder.add_child(star_mi)
