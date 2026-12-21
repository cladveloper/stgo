extends RefCounted
## Construye un arquetipo (archetypes.gd) según la gramática de un estilo
## (styles.gd). Pies en y = 0, mirando a +Z, derecha del personaje = -X.
## Solo primitivas + materiales del estilo: estudios de estilo, no modelos finales.

const Styles := preload("res://art-direction/exploration-01/source/styles.gd")


static func build(spec: Dictionary, st: Dictionary) -> Node3D:
	var b := Builder.new()
	return b.run(spec, st)


class Builder:
	var spec: Dictionary
	var st: Dictionary
	var root: Node3D
	var rng := RandomNumberGenerator.new()
	var _mats := {}

	# Medidas derivadas.
	var H: float
	var u: float
	var head_r: float
	var leg: float
	var neck: float
	var torso_h: float
	var half_w: float
	var limb_r: float
	var hip_y: float
	var neck_y: float
	var hc: Vector3
	var head_scale := Vector3.ONE
	var hand_pos := {}

	func run(p_spec: Dictionary, p_st: Dictionary) -> Node3D:
		spec = p_spec
		st = p_st
		rng.seed = hash(spec.id + st.id)
		root = Node3D.new()
		root.name = spec.id
		root.set_meta("style", st.id)
		root.set_meta("archetype", spec.id)
		_measure()
		_legs()
		_torso()
		_arms()
		_head()
		_props()
		root.set_meta("head_center", hc)
		root.set_meta("head_radius", head_r)
		if st.id == "tinta":
			# Sombra de contacto plana (el estilo no usa sombras del motor).
			var disc := _cyl(root, half_w * 2.2, half_w * 2.2, 0.01, Vector3(0, 0.006, 0), Vector3.ZERO, _m("pupil", Color("3a3346")))
			disc.scale = Vector3(1, 1, 0.6)
		return root

	# --- Medidas -----------------------------------------------------------

	func _measure() -> void:
		var sp: String = spec.species
		H = spec.height * st.height_scale
		u = H / 1.75
		var build: float = spec.build
		var head_mult: float = {"frog": 0.95, "mage": 1.0, "cyclops": 0.78}.get(sp, 1.0)
		var leg_mult: float = {"frog": 0.8, "cyclops": 0.95}.get(sp, 1.0)
		head_r = H * st.head_ratio * head_mult * 0.5
		leg = H * st.leg_ratio * leg_mult
		neck = 0.0 if sp == "frog" else H * st.neck_ratio
		torso_h = H - head_r * 2.0 - leg - neck
		var build_k := 0.72 + 0.7 * build
		half_w = 0.16 * u * st.torso_w * build_k * (1.25 if sp == "cyclops" else 1.0)
		limb_r = 0.05 * u * st.limb_thick * (0.7 + 0.75 * build)
		hip_y = leg
		neck_y = hip_y + torso_h
		hc = Vector3(0, neck_y + neck + head_r, 0)
		match st.head:
			"sphere": head_scale = Vector3(1, 1.05, 0.95)
			"ball": head_scale = Vector3(1.08, 1, 1)
			"bean": head_scale = Vector3(0.95, 1.08, 0.95)
			"angular": head_scale = Vector3(0.85, 1, 0.9)
			"block": head_scale = Vector3(0.85, 1, 0.85)
			"long": head_scale = Vector3(0.78, 1.35, 0.85)
		if sp == "frog":
			head_scale = Vector3(1.55, 0.8, 1.1)
			hc.y -= head_r * 0.15

	# --- Materiales y primitivas ---------------------------------------------

	func _m(role: String, c: Color) -> Material:
		var key := "%s|%s" % [role, c.to_html()]
		if not _mats.has(key):
			_mats[key] = Styles.material(st.id, c, role)
		return _mats[key]

	func _p(role: String, key: String) -> Material:
		return _m(role, Color(spec.palette[key]))

	func _finish(mi: MeshInstance3D) -> MeshInstance3D:
		if st.jitter > 0.0:
			mi.rotation_degrees += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * st.jitter
		return mi

	func _sph(parent: Node3D, r: float, pos: Vector3, scl: Vector3, mat: Material) -> MeshInstance3D:
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = maxi(st.segs, 6)
		m.rings = maxi(st.rings, 3)
		return _mesh(parent, m, pos, Vector3.ZERO, scl, mat)

	func _cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
		var m := CylinderMesh.new()
		m.top_radius = rt
		m.bottom_radius = rb
		m.height = h
		m.radial_segments = maxi(st.segs, 4)
		m.rings = 0
		return _mesh(parent, m, pos, rot, Vector3.ONE, mat)

	func _box(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
		var m := BoxMesh.new()
		m.size = size
		return _mesh(parent, m, pos, rot, Vector3.ONE, mat)

	func _mesh(parent: Node3D, m: Mesh, pos: Vector3, rot: Vector3, scl: Vector3, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot
		mi.scale = scl
		parent.add_child(mi)
		return _finish(mi)

	## Cilindro alineado entre dos puntos (top en b).
	func _seg(a: Vector3, b: Vector3, ra: float, rb: float, mat: Material) -> MeshInstance3D:
		var d := b - a
		var m := CylinderMesh.new()
		m.top_radius = rb
		m.bottom_radius = ra
		m.height = d.length()
		m.radial_segments = maxi(st.segs, 4)
		m.rings = 0
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		var basis := Basis(Quaternion(Vector3.UP, d.normalized())) if d.normalized().dot(Vector3.UP) > -0.999 else Basis.IDENTITY
		mi.transform = Transform3D(basis, (a + b) * 0.5)
		root.add_child(mi)
		return _finish(mi)

	## Extremidad entre dos puntos según el vocabulario del estilo.
	func _limb(a: Vector3, b: Vector3, ra: float, rb: float, mat: Material) -> void:
		match st.limb:
			"cyl":
				_seg(a, b, ra, rb, mat)
			"capsule":
				_seg(a, b, ra, rb, mat)
				_sph(root, ra, a, Vector3.ONE, mat)
				_sph(root, rb, b, Vector3.ONE, mat)
			"taper":
				_seg(a, b, ra * 1.15, rb * 0.55, mat)
			"segmented":
				# Pieza tallada con separación en las articulaciones.
				var gap := (b - a).normalized() * limb_r * 0.55
				_seg(a + gap, b - gap, ra, rb * 0.9, mat)
			"spindle":
				_seg(a, b, ra * 0.9, rb * 0.6, mat)
		if st.joints:
			var joint_col: Color = Color("8a6a48") if st.id == "retablo" else Color(spec.palette.skin)
			_sph(root, ra * (1.25 if st.id == "retablo" else 1.1), a, Vector3.ONE, _m("joint", joint_col))

	# --- Cuerpo ---------------------------------------------------------------

	func _legs() -> void:
		var robe: bool = spec.bottom == "robe"
		var leg_mat: Material = _p("skin", "skin") if spec.bottom == "bare" else _p("cloth", "bottom")
		var foot_h: float = 0.07 * u * st.foot
		var stance := half_w * 0.5
		for s in [1.0, -1.0]:
			var hip := Vector3(stance * s, hip_y, 0)
			var ankle := Vector3(stance * s * 1.05, foot_h, 0)
			var knee := (hip + ankle) * 0.5 + Vector3(0, 0, 0.01)
			if not robe:
				_limb(hip, knee, limb_r * 1.15, limb_r, leg_mat)
				_limb(knee, ankle, limb_r, limb_r * 0.85, leg_mat)
				if st.joints:
					_sph(root, limb_r * 1.1, ankle, Vector3.ONE, _m("joint", Color("8a6a48") if st.id == "retablo" else Color(spec.palette.skin)))
			_foot(ankle, s)
		# Cadera / pelvis.
		if not robe:
			var pelvis_h := torso_h * 0.28
			_torso_shape(hip_y + pelvis_h * 0.35, pelvis_h, half_w * 0.95, leg_mat)

	func _foot(ankle: Vector3, s: float) -> void:
		var shoes: String = spec.shoes
		var fl: float = 0.27 * u * st.foot * (1.35 if spec.species == "frog" else 1.0) * (1.25 if spec.species == "cyclops" else 1.0)
		var fw: float = limb_r * 2.0 * minf(st.foot, 1.3)
		var fh: float = 0.09 * u * minf(st.foot, 1.2)
		var mat := _p("skin", "skin") if shoes == "bare" else _p("leather" if shoes in ["boots", "shoes"] else "cloth", "shoes")
		var c := Vector3(ankle.x, fh * 0.5, fl * 0.28)
		match st.id:
			"vinilo", "plastilina":
				_sph(root, 0.5, c + Vector3(0, fh * 0.1, 0), Vector3(fw * 1.2, fh * 1.4, fl), mat)
			"sombra":
				var toe := _cyl(root, 0.0, fw * 0.5, fl * 1.1, c + Vector3(0, 0, fl * 0.2), Vector3(80, 0, 0), mat)
				toe.scale = Vector3(1, 1, 0.6)
			"tinta":
				_box(root, Vector3(fw, fh, fl), c, Vector3.ZERO, mat)
				_cyl(root, 0.0, fw * 0.5, fl * 0.35, c + Vector3(0, -fh * 0.1, fl * 0.6), Vector3(90, 0, 0), mat)
			_:
				_box(root, Vector3(fw, fh, fl), c, Vector3.ZERO, mat)
		if shoes == "boots":
			_cyl(root, limb_r * 1.35, limb_r * 1.3, 0.24 * u, ankle + Vector3(0, 0.1 * u, 0), Vector3.ZERO, mat)
			_box(root, Vector3(fw * 1.12, fh * 0.35, fl * 1.05), Vector3(c.x, fh * 0.15, c.z), Vector3.ZERO, _m("leather", Color("1a1410")))
		elif shoes == "sneakers":
			_box(root, Vector3(fw * 1.06, fh * 0.3, fl * 1.03), Vector3(c.x, fh * 0.13, c.z), Vector3.ZERO, _p("cloth", "accent"))
		elif shoes == "bare" and spec.species == "cyclops":
			for t in 3:
				_sph(root, fw * 0.22, Vector3(c.x + (t - 1) * fw * 0.3, fh * 0.3, c.z + fl * 0.48), Vector3.ONE, mat)

	func _torso_shape(cy: float, h: float, w: float, mat: Material) -> void:
		match st.torso:
			"cyl":
				var t := _cyl(root, w, w * 0.92, h, Vector3(0, cy, 0), Vector3.ZERO, mat)
				t.scale = Vector3(1, 1, 0.72)
			"egg":
				_sph(root, 0.5, Vector3(0, cy, 0), Vector3(w * 2.0, h * 1.12, w * 1.6), mat)
			"wedge":
				var t := _cyl(root, w * st.shoulder * 0.8, w * 0.55, h, Vector3(0, cy, 0), Vector3.ZERO, mat)
				t.scale = Vector3(1, 1, 0.58)
			"block":
				_box(root, Vector3(w * 2.0, h, w * 1.35), Vector3(0, cy, 0), Vector3.ZERO, mat)
			"hunch":
				var t := _sph(root, 0.5, Vector3(0, cy, 0.03), Vector3(w * 1.9, h * 1.1, w * 1.5), mat)
				t.rotation_degrees.x = 14.0

	func _torso() -> void:
		var top: String = spec.top
		var mat := _p("skin", "skin") if top == "bare" else _p("leather" if top == "leather" else "cloth", "top")
		var cy := hip_y + torso_h * 0.55
		var th := torso_h * 0.9
		_torso_shape(cy, th, half_w, mat)
		var front: float = half_w * (0.72 if st.torso != "egg" else 0.8)
		match top:
			"hoodie":
				_sph(root, 0.5, Vector3(0, neck_y - torso_h * 0.02, -half_w * 0.45), Vector3(half_w * 1.6, torso_h * 0.28, half_w * 1.0), mat)
				_box(root, Vector3(half_w * 1.1, torso_h * 0.2, 0.02 * u), Vector3(0, hip_y + torso_h * 0.3, front), Vector3.ZERO, _m("cloth", Color(spec.palette.top).darkened(0.15)))
			"leather":
				_box(root, Vector3(0.018 * u, torso_h * 0.75, 0.02 * u), Vector3(half_w * 0.15, cy, front), Vector3.ZERO, _p("eye_white", "accent"))
				for s in [1.0, -1.0]:
					_box(root, Vector3(half_w * 0.55, torso_h * 0.22, 0.03 * u), Vector3(half_w * 0.4 * s, neck_y - torso_h * 0.1, front * 0.95), Vector3(0, 0, 25 * s), mat)
			"shirt_tie":
				_box(root, Vector3(half_w * 0.28, torso_h * 0.6, 0.025 * u), Vector3(0, neck_y - torso_h * 0.33, front), Vector3.ZERO, _p("cloth", "accent"))
				_box(root, Vector3(half_w * 2.05, torso_h * 0.08, half_w * 1.5), Vector3(0, hip_y + torso_h * 0.1, 0), Vector3.ZERO, _p("leather", "shoes"))
			"robe":
				_cyl(root, half_w * 1.05, half_w * 2.1, hip_y + torso_h * 0.15, Vector3(0, (hip_y + torso_h * 0.15) * 0.5, 0), Vector3.ZERO, mat)
				_box(root, Vector3(half_w * 2.1, torso_h * 0.09, half_w * 1.6), Vector3(0, hip_y + torso_h * 0.18, 0), Vector3.ZERO, _p("emissive" if st.id == "sombra" else "cloth", "accent"))
			"bare":
				# Overol: peto y tirantes sobre el torso desnudo del cíclope.
				var denim := _p("cloth", "bottom")
				_box(root, Vector3(half_w * 1.3, torso_h * 0.42, 0.04 * u), Vector3(0, hip_y + torso_h * 0.3, front), Vector3.ZERO, denim)
				for s in [1.0, -1.0]:
					_box(root, Vector3(0.05 * u, torso_h * 0.6, 0.03 * u), Vector3(half_w * 0.45 * s, hip_y + torso_h * 0.7, front * 0.97), Vector3(0, 0, -8 * s), denim)
		# Cuello.
		if neck > 0.0:
			_cyl(root, limb_r * 0.9, limb_r * 1.0, neck * 1.4, Vector3(0, neck_y + neck * 0.5, 0), Vector3.ZERO, _p("skin", "skin"))

	func _arms() -> void:
		var top: String = spec.top
		var sleeve := _p("skin", "skin") if top == "bare" else _p("leather" if top == "leather" else "cloth", "top")
		if top == "shirt_tie":
			sleeve = _p("cloth", "top")
		var sp: String = spec.species
		var L: float = H * st.arm_ratio * (1.2 if sp == "cyclops" else 1.0)
		var shoulder_x: float = half_w * st.shoulder * 0.95 * (0.85 if st.torso == "egg" else 1.0)
		var sy := neck_y - torso_h * 0.08
		var ar := limb_r * (1.25 if sp == "cyclops" else 0.9)
		for s in [1.0, -1.0]:
			var holds: bool = s < 0 and spec.prop != ""
			var sh := Vector3(shoulder_x * s, sy, 0)
			var hand := sh + Vector3(L * (0.1 if holds else 0.14) * s, -L, 0.06 if holds else 0.0)
			var elbow := (sh + hand) * 0.5 + Vector3(0, 0, -0.03 * u)
			_limb(sh, elbow, ar * 1.1, ar, sleeve)
			_limb(elbow, hand, ar, ar * 0.85, sleeve)
			if top == "robe":
				_cyl(root, ar * 1.2, ar * 2.3, L * 0.25, hand + Vector3(0, L * 0.16, 0), Vector3.ZERO, sleeve)
			_hand(hand, s)
			hand_pos[s] = hand

	func _hand(at: Vector3, s: float) -> void:
		var sp: String = spec.species
		var hr: float = limb_r * 1.25 * st.hand * (1.4 if sp == "cyclops" else 1.0)
		var skin := _p("skin", "skin")
		var c := at + Vector3(0, -hr * 0.6, 0)
		_sph(root, hr, c, Vector3(0.85, 1.1, 0.7), skin)
		if st.fingers:
			var fl: float = hr * (2.2 if st.id == "sombra" and sp != "cyclops" else 1.0)
			for f in 3:
				var off := Vector3((f - 1) * hr * 0.45, 0, hr * 0.1)
				_seg(c + off - Vector3(0, hr * 0.5, 0), c + off - Vector3(0, hr * 0.5 + fl, 0), hr * 0.22, hr * 0.14, skin)

	# --- Cabeza y rostro ---------------------------------------------------------

	func _head() -> void:
		var sp: String = spec.species
		var skin := _p("skin", "skin")
		if sp == "mage" and st.get("hooded_mage", false):
			skin = _m("pupil", Color("0e0d14")) # la cabeza es la sombra bajo el sombrero
		var r := head_r
		match st.head:
			"angular":
				_sph(root, r, hc, head_scale, skin)
				if sp != "frog":
					_cyl(root, r * 0.75, r * 0.2, r * 0.9, hc + Vector3(0, -r * 0.65, r * 0.08), Vector3(-8, 0, 0), skin)
			"block":
				if sp == "frog":
					_sph(root, r, hc, head_scale, skin)
				else:
					_box(root, Vector3(r * 1.7, r * 2.0, r * 1.7), hc, Vector3.ZERO, skin)
			_:
				_sph(root, r, hc, head_scale, skin)
		var fz := r * head_scale.z
		if st.head == "block" and sp != "frog":
			fz = r * 0.85

		# Rasgos de especie.
		match sp:
			"frog":
				for s in [1.0, -1.0]:
					_sph(root, r * 0.42, hc + Vector3(r * 0.72 * s, r * 0.62, r * 0.3), Vector3.ONE, skin)
				_box(root, Vector3(r * 1.7, r * 0.05, r * 0.05), hc + Vector3(0, -r * 0.18, fz * 0.97), Vector3(0, 0, 0), _m("pupil", Color("2a1a14")))
			"mage" when st.get("hooded_mage", false):
				# Sin rostro: sombrero de ala ancha y una cara en sombra.
				_cyl(root, 0.0, r * 1.05, r * 1.9, hc + Vector3(0, r * 1.35, -r * 0.05), Vector3(-6, 0, 0), _p("cloth", "top"))
				_cyl(root, r * 2.7, r * 2.7, r * 0.1, hc + Vector3(0, r * 0.55, 0), Vector3(4, 0, -6), _p("cloth", "top"))
				_cyl(root, r * 0.75, r * 0.85, r * 0.5, hc + Vector3(0, -r * 0.85, 0), Vector3.ZERO, _p("hair", "shoes")) # bufanda
			"mage":
				for s in [1.0, -1.0]:
					var ear := _cyl(root, 0.0, r * 0.28, r * 1.1, hc + Vector3(r * 1.05 * s, r * 0.15, -r * 0.1), Vector3(0, 0, -70 * s), skin)
					ear.scale = Vector3(1, 1, 0.45)
				_cyl(root, 0.0, r * 1.15, r * 2.8, hc + Vector3(0, r * 2.05, -r * 0.1), Vector3(-10, 0, 0), _p("cloth", "top"))
				_cyl(root, r * 1.9, r * 1.9, r * 0.12, hc + Vector3(0, r * 0.7, 0), Vector3.ZERO, _p("cloth", "top"))
				_cyl(root, r * 0.75, 0.0, r * 1.6, hc + Vector3(0, -r * 1.35, fz * 0.5), Vector3(14, 0, 0), _p("hair", "hair"))
			"cyclops":
				_cyl(root, 0.0, r * 0.2, r * 0.6, hc + Vector3(0, r * 0.95, fz * 0.3), Vector3(-25, 0, 0), _p("hair", "accent"))
				_box(root, Vector3(r * 1.3, r * 0.5, r * 0.6), hc + Vector3(0, -r * 0.6, fz * 0.55), Vector3.ZERO, skin)
				for t in 2:
					_box(root, Vector3(r * 0.14, r * 0.2, r * 0.1), hc + Vector3((t - 0.5) * r * 0.55, -r * 0.35, fz * 0.83), Vector3.ZERO, _p("eye_white", "accent"))

		# Pelo.
		match spec.hair:
			"beanie":
				_sph(root, r * 1.06, hc + Vector3(0, r * 0.32, -r * 0.03), Vector3(head_scale.x, 0.72, head_scale.z), _p("cloth", "accent"))
				_sph(root, r * 0.22, hc + Vector3(0, r * 1.15, 0), Vector3.ONE, _p("cloth", "accent"))
			"bob":
				_sph(root, r * 1.12, hc + Vector3(0, r * 0.1, -r * 0.16), head_scale * Vector3(1.0, 1.0, 1.0), _p("hair", "hair"))
				_box(root, Vector3(r * 1.5 * head_scale.x, r * 0.35, r * 0.4), hc + Vector3(0, r * 0.75, fz * 0.62), Vector3(-15, 0, 0), _p("hair", "hair"))

		var hooded: bool = sp == "mage" and st.get("hooded_mage", false)
		_eyes(fz)
		if sp in ["human", "mage", "cyclops"] and not hooded:
			_nose(fz)
		if sp == "human":
			_box(root, Vector3(r * 0.45, r * 0.05, r * 0.05), hc + Vector3(0, -r * 0.45 * head_scale.y, fz * 0.88), Vector3.ZERO, _m("pupil", Color("3a1e18")))

	func _eyes(fz: float) -> void:
		var r := head_r
		var one: bool = spec.eyes == 1
		var sp: String = spec.species
		var flat_face: bool = st.head == "block" and sp != "frog" # cara plana: pintar en la superficie
		var size := r * (2.0 if one else 1.0) * (1.15 if sp == "cyclops" and one else 1.0)
		var positions := []
		if sp == "frog":
			for s in [1.0, -1.0]:
				positions.append(hc + Vector3(r * 0.72 * s, r * 0.68, r * 0.62))
		elif one:
			positions.append(hc + Vector3(0, r * 0.18 * head_scale.y, fz * (1.0 if flat_face else 0.9)))
		else:
			for s in [1.0, -1.0]:
				positions.append(hc + Vector3(r * 0.36 * head_scale.x * s, r * 0.14 * head_scale.y, fz * (1.0 if flat_face else 0.86)))
		var white := _m("eye_white", Color("f4f1ea"))
		var black := _m("pupil", Color("121014"))
		if sp == "mage" and st.get("hooded_mage", false):
			# Un ojo de gato luminoso en la sombra del sombrero.
			var p0 := hc + Vector3(0, r * 0.05, fz * 0.97)
			_sph(root, r * 0.3, p0, Vector3(1.0, 1.15, 0.35), _p("emissive", "accent"))
			_box(root, Vector3(r * 0.07, r * 0.42, r * 0.05), p0 + Vector3(0, 0, r * 0.1), Vector3.ZERO, black)
			return
		for i in positions.size():
			var p: Vector3 = positions[i]
			var e: float = size * (1.0 + (0.12 if i == 0 and st.id == "plastilina" else 0.0))
			match st.eyes:
				"oval":
					_sph(root, e * 0.27, p, Vector3(1, 1.3, 0.55), white)
					_sph(root, e * 0.1, p + Vector3(0, -e * 0.02, e * 0.14), Vector3.ONE, black)
				"dot":
					_sph(root, e * 0.15, p, Vector3(1, 1.2, 0.6), black)
					_sph(root, e * 0.04, p + Vector3(e * 0.05, e * 0.07, e * 0.08), Vector3.ONE, white)
				"button":
					_cyl(root, e * 0.24, e * 0.24, e * 0.05, p, Vector3(90, 0, 0), white)
					_cyl(root, e * 0.11, e * 0.11, e * 0.06, p + Vector3(e * 0.03, 0, e * 0.02), Vector3(90, 0, 0), black)
				"ink":
					_sph(root, e * 0.24, p, Vector3(1.35, 0.8, 0.4), white)
					_sph(root, e * 0.085, p + Vector3(0, 0, e * 0.08), Vector3(0.6, 1.5, 0.5), black)
					_box(root, Vector3(e * 0.6, e * 0.08, e * 0.06), p + Vector3(0, e * 0.3, e * 0.02), Vector3(0, 0, -12.0 * signf(p.x - hc.x) if not one else 0.0), black)
				"painted":
					_cyl(root, e * 0.22, e * 0.22, e * 0.02, p + Vector3(0, 0, e * 0.02), Vector3(90, 0, 0), white)
					_cyl(root, e * 0.1, e * 0.1, e * 0.025, p + Vector3(0, -e * 0.02, e * 0.03), Vector3(90, 0, 0), black)
					_box(root, Vector3(e * 0.4, e * 0.05, e * 0.02), p + Vector3(0, e * 0.3, e * 0.02), Vector3.ZERO, black)
					if not one and sp == "human":
						_cyl(root, e * 0.12, e * 0.12, e * 0.02, p + Vector3(signf(p.x) * e * 0.12, -e * 0.38, -e * 0.01), Vector3(90, 0, 0), _m("cloth", Color("e07a6a")))
				"ringed":
					# Ojo grande con anillo de tinta y brillo.
					_sph(root, e * 0.28, p + Vector3(0, 0, -e * 0.03), Vector3(1, 1.25, 0.5), black)
					_sph(root, e * 0.26, p, Vector3(1, 1.25, 0.5), white)
					_sph(root, e * 0.11, p + Vector3(0, -e * 0.02, e * 0.12), Vector3.ONE, black)
					_sph(root, e * 0.035, p + Vector3(e * 0.05, e * 0.05, e * 0.17), Vector3.ONE, white)
				"glow":
					_sph(root, e * 0.26, p + Vector3(0, 0, -e * 0.04), Vector3(1, 0.85, 0.5), black)
					_sph(root, e * (0.08 if i == 0 else 0.065), p + Vector3(0, 0, e * 0.06), Vector3.ONE, _m("pupil", Color("ffd36b")))

	func _nose(fz: float) -> void:
		var r := head_r
		var skin := _m("skin", Color(spec.palette.skin).darkened(0.08))
		var p := hc + Vector3(0, -r * 0.12 * head_scale.y, fz * 0.95)
		if spec.eyes == 1:
			p.y -= r * 0.2
		match st.nose:
			"ball":
				_sph(root, r * 0.17, p, Vector3(0.9, 0.8, 1.4), skin)
			"small":
				_sph(root, r * 0.12, p, Vector3.ONE, skin)
			"triangle":
				_cyl(root, 0.0, r * 0.15, r * 0.4, p + Vector3(0, 0, r * 0.12), Vector3(80, 0, 0), skin)
			"peg":
				_cyl(root, r * 0.08, r * 0.08, r * 0.35, p + Vector3(0, 0, r * 0.12), Vector3(90, 0, 0), skin)
			"spike":
				_cyl(root, 0.0, r * 0.1, r * 0.75, p + Vector3(0, -r * 0.05, r * 0.3), Vector3(100, 0, 0), skin)

	# --- Objetos -----------------------------------------------------------------

	func _props() -> void:
		if not hand_pos.has(-1.0):
			return
		var h: Vector3 = hand_pos[-1.0]
		match spec.prop:
			"briefcase":
				var leather := _m("leather", Color("6b3f22"))
				_box(root, Vector3(0.42 * u, 0.3 * u, 0.1 * u), h + Vector3(0, -0.28 * u, 0.02), Vector3.ZERO, leather)
				_box(root, Vector3(0.14 * u, 0.04 * u, 0.04 * u), h + Vector3(0, -0.11 * u, 0.02), Vector3.ZERO, leather)
			"staff":
				var wood := _m("joint" if st.id == "retablo" else "leather", Color("6a4a2c"))
				var top := H * 1.08
				_seg(Vector3(h.x - 0.05 * u, 0.0, h.z + 0.08), Vector3(h.x - 0.05 * u, top, h.z + 0.08), limb_r * 0.55, limb_r * 0.45, wood)
				_sph(root, 0.09 * u, Vector3(h.x - 0.05 * u, top + 0.08 * u, h.z + 0.08), Vector3.ONE, _p("emissive", "accent"))
