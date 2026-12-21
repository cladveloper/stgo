extends Node3D
## Sol + WorldEnvironment + cielo configurados desde un perfil de iluminación.
## Reutilizable: agregar a cualquier escena y llamar `apply(perfil)`.

const SKY_SHADER := preload("res://shaders/sky.gdshader")

var sun: DirectionalLight3D
var rim: DirectionalLight3D
var environment: Environment
var _sky_material: ShaderMaterial


func _init() -> void:
	name = "LightingRig"
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = _sky_material

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.adjustment_enabled = true
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_blend_splits = true
	add_child(sun)

	rim = DirectionalLight3D.new()
	rim.name = "Rim"
	rim.shadow_enabled = false
	rim.light_specular = 0.6
	add_child(rim)


func apply(p: Resource) -> void:
	sun.rotation_degrees = Vector3(-p.sun_elevation_deg, p.sun_azimuth_deg, 0)
	sun.light_color = p.sun_color
	sun.light_energy = p.sun_energy
	sun.directional_shadow_mode = p.shadow_mode
	sun.directional_shadow_max_distance = p.shadow_max_distance
	sun.shadow_blur = p.shadow_blur
	sun.shadow_bias = p.shadow_bias
	sun.shadow_normal_bias = p.shadow_normal_bias
	RenderingServer.directional_soft_shadow_filter_set_quality(p.shadow_filter_quality)

	rim.visible = p.rim_energy > 0.0
	rim.light_energy = p.rim_energy
	rim.light_color = p.rim_color
	rim.rotation_degrees = Vector3(-p.rim_elevation_deg, p.sun_azimuth_deg + p.rim_azimuth_offset_deg, 0)

	_sky_material.set_shader_parameter("zenith_color", p.sky_zenith_color)
	_sky_material.set_shader_parameter("horizon_color", p.sky_horizon_color)
	_sky_material.set_shader_parameter("cloud_color", p.sky_cloud_color)

	var env := environment
	env.ambient_light_source = p.ambient_source
	env.ambient_light_color = p.ambient_color
	env.ambient_light_energy = p.ambient_energy
	env.ambient_light_sky_contribution = p.ambient_sky_contribution

	env.tonemap_mode = p.tonemap_mode
	env.tonemap_exposure = p.tonemap_exposure
	env.tonemap_white = p.tonemap_white
	env.adjustment_saturation = p.saturation
	env.adjustment_contrast = p.contrast
	env.adjustment_brightness = p.brightness

	env.glow_enabled = p.glow_enabled
	env.glow_intensity = p.glow_intensity
	env.glow_strength = p.glow_strength
	env.glow_bloom = p.glow_bloom
	env.glow_hdr_threshold = p.glow_hdr_threshold
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	env.fog_enabled = p.fog_enabled
	env.fog_light_color = p.fog_color
	env.fog_density = p.fog_density
	env.fog_aerial_perspective = p.fog_aerial_perspective
	env.fog_sky_affect = p.fog_sky_affect

	env.ssao_enabled = p.ssao_enabled
	RenderingServer.global_shader_parameter_set("contact_ao_strength", p.contact_ao_strength)
	RenderingServer.global_shader_parameter_set("contact_ao_height", p.contact_ao_height)
