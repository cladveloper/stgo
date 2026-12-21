extends RefCounted
## Seis direcciones de arte como "gramáticas" que interpretan los mismos arquetipos.
## Cada una define proporciones, vocabulario de formas, rostro, materiales e
## iluminación. El constructor (body_builder.gd) es común; las diferencias
## salen de estas reglas.

const LP := preload("res://scripts/lowpoly.gd")
const CLAY := preload("res://art-direction/exploration-01/source/shaders/clay.gdshader")
const INK := preload("res://art-direction/exploration-01/source/shaders/ink.gdshader")
const INK_OUTLINE := preload("res://art-direction/exploration-01/source/shaders/ink_outline.gdshader")
const WOOD := preload("res://art-direction/exploration-01/source/shaders/wood.gdshader")

## Proporciones (fracción de la altura total): head, leg, arm, neck.
## limb: cyl | capsule | taper | segmented | spindle
## torso: cyl | egg | wedge | block | hunch
## head: sphere | ball | bean | angular | block | long
## eyes: oval | dot | button | ink | painted | glow
const STYLES := [
	{
		"id": "facetado", "name": "Facetado Andino",
		"head_ratio": 0.23, "leg_ratio": 0.42, "arm_ratio": 0.36, "neck_ratio": 0.03,
		"limb_thick": 1.0, "torso_w": 1.0, "shoulder": 1.1, "hand": 1.0, "foot": 1.0,
		"segs": 7, "rings": 4, "limb": "cyl", "torso": "cyl", "head": "sphere",
		"eyes": "oval", "nose": "ball", "joints": false, "jitter": 0.0, "fingers": false,
		"height_scale": 1.0,
	},
	{
		"id": "vinilo", "name": "Vinilo Coleccionable",
		"head_ratio": 0.4, "leg_ratio": 0.22, "arm_ratio": 0.26, "neck_ratio": 0.0,
		"limb_thick": 1.55, "torso_w": 1.25, "shoulder": 0.95, "hand": 0.9, "foot": 1.3,
		"segs": 32, "rings": 16, "limb": "capsule", "torso": "egg", "head": "ball",
		"eyes": "dot", "nose": "none", "joints": false, "jitter": 0.0, "fingers": false,
		"height_scale": 0.62,
	},
	{
		"id": "plastilina", "name": "Plastilina Stop-Motion",
		"head_ratio": 0.3, "leg_ratio": 0.3, "arm_ratio": 0.33, "neck_ratio": 0.0,
		"limb_thick": 1.35, "torso_w": 1.2, "shoulder": 1.0, "hand": 1.25, "foot": 1.25,
		"segs": 20, "rings": 10, "limb": "capsule", "torso": "egg", "head": "bean",
		"eyes": "button", "nose": "small", "joints": false, "jitter": 6.0, "fingers": true,
		"height_scale": 0.85,
	},
	{
		"id": "tinta", "name": "Tinta Gráfica",
		"head_ratio": 0.17, "leg_ratio": 0.5, "arm_ratio": 0.44, "neck_ratio": 0.04,
		"limb_thick": 0.75, "torso_w": 0.95, "shoulder": 1.55, "hand": 1.45, "foot": 1.55,
		"segs": 10, "rings": 6, "limb": "taper", "torso": "wedge", "head": "angular",
		"eyes": "ink", "nose": "triangle", "joints": false, "jitter": 0.0, "fingers": true,
		"height_scale": 1.0,
	},
	{
		"id": "retablo", "name": "Retablo de Madera",
		"head_ratio": 0.24, "leg_ratio": 0.42, "arm_ratio": 0.38, "neck_ratio": 0.05,
		"limb_thick": 0.95, "torso_w": 1.05, "shoulder": 1.1, "hand": 0.95, "foot": 1.05,
		"segs": 12, "rings": 6, "limb": "segmented", "torso": "block", "head": "block",
		"eyes": "painted", "nose": "peg", "joints": true, "jitter": 0.0, "fingers": false,
		"height_scale": 1.0,
	},
	{
		"id": "sombra", "name": "Sombra Lunar",
		"head_ratio": 0.2, "leg_ratio": 0.54, "arm_ratio": 0.5, "neck_ratio": 0.06,
		"limb_thick": 0.55, "torso_w": 0.72, "shoulder": 0.95, "hand": 1.7, "foot": 0.65,
		"segs": 14, "rings": 8, "limb": "spindle", "torso": "hunch", "head": "long",
		"eyes": "glow", "nose": "spike", "joints": true, "jitter": 0.0, "fingers": true,
		"height_scale": 1.08,
	},
	{
		# Derivada de las referencias del usuario: facetado con pinceladas, ojos
		# grandes con anillo de tinta, cabezas grandes y cuellos largos, mago sin
		# rostro con un ojo luminoso, paleta terrosa sobre pizarra.
		"id": "pincelada", "name": "Pincelada Facetada",
		"head_ratio": 0.3, "leg_ratio": 0.38, "arm_ratio": 0.37, "neck_ratio": 0.055,
		"limb_thick": 0.85, "torso_w": 1.0, "shoulder": 1.05, "hand": 1.4, "foot": 1.35,
		"segs": 7, "rings": 5, "limb": "cyl", "torso": "cyl", "head": "sphere",
		"eyes": "ringed", "nose": "small", "joints": false, "jitter": 0.0, "fingers": false,
		"height_scale": 1.0, "hooded_mage": true,
	},
]

## Paleta por estilo: transforma los colores del arquetipo.
static func tint(style_id: String, c: Color, role: String) -> Color:
	match style_id:
		"vinilo":
			# Colores de juguete: más saturados y claros.
			var h := c
			h.s = clampf(c.s * 1.35 + 0.08, 0.0, 1.0)
			h.v = clampf(c.v * 1.12 + 0.05, 0.0, 1.0)
			return h
		"plastilina":
			var h := c
			h.s = clampf(c.s * 1.15, 0.0, 1.0)
			return h.lerp(Color("e8c9a0"), 0.08)
		"tinta":
			var h := c
			h.s = clampf(c.s * 1.25, 0.0, 1.0)
			return h
		"retablo":
			# Pintura de artesanía sobre madera: cálida, algo apagada.
			return c.lerp(Color("c98a4a"), 0.18)
		"pincelada":
			# Terroso: un poco menos saturado y tirado hacia el ocre.
			if role in ["accent", "emissive"]:
				return c
			var h := c
			h.s = c.s * 0.85
			return h.lerp(Color("7a6650"), 0.1)
		"sombra":
			# Desaturado y frío; los acentos brillan aparte.
			if role == "accent":
				return c
			var h := c
			h.s = c.s * 0.55
			h.v = clampf(c.v * 0.85, 0.0, 1.0)
			return h.lerp(Color("3a4566"), 0.18)
	return c


## Material por estilo y rol (skin, cloth, leather, eye_white, pupil, emissive, hair, joint, metal).
static func material(style_id: String, c: Color, role: String) -> Material:
	var col := tint(style_id, c, role)
	match style_id:
		"facetado":
			if role == "emissive":
				var e := StandardMaterial3D.new()
				e.albedo_color = col
				e.emission_enabled = true
				e.emission = col
				e.emission_energy_multiplier = 1.5
				return e
			var jitter := 0.0 if role in ["eye_white", "pupil"] else (0.15 if role == "hair" else 0.04)
			return LP.mat(col, jitter, 0.3)
		"vinilo":
			var m := StandardMaterial3D.new()
			m.albedo_color = col
			m.roughness = 0.08 if role == "pupil" else 0.28
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.12
			m.rim_enabled = true
			m.rim = 0.35
			m.rim_tint = 0.6
			if role == "emissive":
				m.emission_enabled = true
				m.emission = col
			return m
		"plastilina":
			var m := ShaderMaterial.new()
			m.shader = CLAY
			m.set_shader_parameter("albedo", col)
			m.set_shader_parameter("lump", 0.0 if role in ["eye_white", "pupil"] else 0.02)
			return m
		"tinta":
			var m := ShaderMaterial.new()
			m.shader = INK
			m.set_shader_parameter("albedo", col)
			m.set_shader_parameter("emissive", role in ["eye_white", "pupil", "emissive"])
			if role not in ["pupil"]:
				var o := ShaderMaterial.new()
				o.shader = INK_OUTLINE
				o.set_shader_parameter("thickness", 0.012 if role == "eye_white" else 0.022)
				m.next_pass = o
			return m
		"retablo":
			var m := ShaderMaterial.new()
			m.shader = WOOD
			var bare := role in ["skin", "joint", "hair"]
			m.set_shader_parameter("albedo", col)
			m.set_shader_parameter("grain", 0.45 if bare else (0.0 if role in ["eye_white", "pupil"] else 0.16))
			m.set_shader_parameter("roughness", 0.7 if bare else 0.42)
			m.set_shader_parameter("emissive", role == "emissive")
			return m
		"pincelada":
			if role in ["emissive"]:
				var e := StandardMaterial3D.new()
				e.albedo_color = col
				e.emission_enabled = true
				e.emission = col
				e.emission_energy_multiplier = 2.5
				return e
			# Pinceladas: triángulos más chicos y con más variación que el facetado.
			var flat := role in ["eye_white", "pupil"]
			return LP.mat(col, 0.0 if flat else (0.2 if role == "hair" else 0.15), 0.085)
		"sombra":
			var m := StandardMaterial3D.new()
			m.albedo_color = col
			m.roughness = 0.85
			m.rim_enabled = true
			m.rim = 0.7
			m.rim_tint = 0.15
			if role in ["emissive", "pupil"]:
				m.emission_enabled = true
				m.emission = Color("ffd36b") if role == "pupil" else col
				m.emission_energy_multiplier = 3.0
				m.albedo_color = Color("ffd36b") if role == "pupil" else col
			return m
	return LP.mat(col)


## Escenario y luz de cada estilo (dentro de un mundo aislado del visor).
static func build_stage(style_id: String) -> Node3D:
	var stage := Node3D.new()
	stage.name = "Stage"
	var env := Environment.new()
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var floor_color := Color("cdb98c")
	var floor_mat: Material = null
	match style_id:
		"facetado":
			var Rig := load("res://scripts/lighting/lighting_rig.gd")
			var Presets := load("res://scripts/lighting/lighting_presets.gd")
			var rig: Node3D = Rig.new()
			stage.add_child(rig)
			rig.apply(Presets.cinematic())
			rig.environment.fog_enabled = false
			stage.remove_child(we)
			we.free()
			floor_mat = LP.mat(floor_color, 0.08, 2.0)
		"vinilo":
			_bg(env, Color("efe3f4"), Color("ffffff"), 0.75)
			_sun(stage, Vector3(-38, 35, 0), Color("fff6ee"), 1.4, true, 3.0)
			_sun(stage, Vector3(-15, 200, 0), Color("c9d8ff"), 0.9, false) # contraluz
			floor_mat = _plain(Color("e4d4ee"), 0.5)
		"plastilina":
			_bg(env, Color("c9b28c"), Color("ffe9cc"), 0.55)
			_sun(stage, Vector3(-42, 50, 0), Color("ffe2b8"), 1.3, true, 2.0)
			_sun(stage, Vector3(-20, -120, 0), Color("b8c8ff"), 0.35, false)
			var m := ShaderMaterial.new()
			m.shader = CLAY
			m.set_shader_parameter("albedo", Color("7d9a52")) # tapete de fieltro
			m.set_shader_parameter("lump", 0.0)
			floor_mat = m
		"tinta":
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("f2ead6")
			env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			var m := ShaderMaterial.new()
			m.shader = INK
			m.set_shader_parameter("albedo", Color("f2ead6"))
			m.set_shader_parameter("emissive", true)
			floor_mat = m
		"retablo":
			_bg(env, Color("1c130e"), Color("5a3c28"), 0.35)
			var spot := SpotLight3D.new()
			spot.position = Vector3(0, 9, 7)
			spot.rotation_degrees = Vector3(-52, 0, 0)
			spot.spot_range = 22.0
			spot.spot_angle = 42.0
			spot.light_energy = 9.0
			spot.light_color = Color("ffd29a")
			spot.shadow_enabled = true
			stage.add_child(spot)
			_sun(stage, Vector3(-25, 150, 0), Color("ffb070"), 0.35, false)
			var m := ShaderMaterial.new()
			m.shader = WOOD
			m.set_shader_parameter("albedo", Color("5a3a22"))
			m.set_shader_parameter("grain", 0.5)
			m.set_shader_parameter("ring_freq", 3.0)
			floor_mat = m
		"pincelada":
			_bg(env, Color("27313f"), Color("9aa8c4"), 0.55)
			_sun(stage, Vector3(-40, 38, 0), Color("ffdcb4"), 1.35, true, 1.5)
			_sun(stage, Vector3(-12, 165, 0), Color("a8bcff"), 1.0, false) # contraluz frío
			floor_mat = LP.mat(Color("c9ccd3"), 0.04, 1.5) # pedestal claro
		"sombra":
			_bg(env, Color("10141f"), Color("4a5880"), 0.7)
			env.fog_enabled = true
			env.fog_light_color = Color("1c2436")
			env.fog_density = 0.012
			env.glow_enabled = true
			env.glow_intensity = 0.8
			_sun(stage, Vector3(-32, -40, 0), Color("b8c8ff"), 1.6, true, 1.0)
			_sun(stage, Vector3(-12, 160, 0), Color("8fa0ff"), 1.4, false) # contraluz frío
			floor_mat = _plain(Color("232a38"), 0.9)
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	LP.mesh(stage, plane, Vector3(0, -0.002, 0), floor_mat)
	return stage


static func _bg(env: Environment, bg: Color, ambient: Color, energy: float) -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy


static func _sun(parent: Node3D, rot: Vector3, color: Color, energy: float, shadows: bool, blur := 1.0) -> void:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = rot
	s.light_color = color
	s.light_energy = energy
	s.shadow_enabled = shadows
	s.shadow_blur = blur
	s.directional_shadow_max_distance = 40.0
	parent.add_child(s)


static func _plain(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
