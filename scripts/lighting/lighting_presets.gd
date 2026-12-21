extends RefCounted
## Presets de iluminación. `legacy` reproduce la iluminación original
## (para comparar antes/después); `cinematic` es la versión golden hour.

const Profile := preload("res://scripts/lighting/lighting_profile.gd")


static func by_name(preset: String) -> Resource:
	match preset:
		"legacy":
			return legacy()
		_:
			return cinematic()


## Iluminación original de la escena (valores por defecto del perfil).
static func legacy() -> Resource:
	var p := Profile.new()
	p.display_name = "legacy"
	p.sun_color = Color("fff0d4")
	p.sun_energy = 1.25
	p.sun_elevation_deg = 48.0
	p.sun_azimuth_deg = 55.0
	p.shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	p.shadow_max_distance = 120.0
	p.ssao_enabled = true
	return p


## Golden hour: sol cálido y bajo, sombras azules, color más saturado.
static func cinematic() -> Resource:
	var p := Profile.new()
	p.display_name = "cinematic"

	p.sun_color = Color("ffcf8f")
	p.sun_energy = 1.2
	p.sun_elevation_deg = 27.0
	p.sun_azimuth_deg = 62.0

	p.shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	p.shadow_max_distance = 90.0
	p.shadow_blur = 2.0
	p.shadow_filter_quality = 2

	p.sky_zenith_color = Color(0.17, 0.45, 0.85)
	p.sky_horizon_color = Color(0.72, 0.88, 0.92)
	p.sky_cloud_color = Color(1.0, 0.95, 0.88)

	p.ambient_source = Environment.AMBIENT_SOURCE_SKY
	p.ambient_color = Color("6a8bd0")
	p.ambient_energy = 0.55
	# Más aporte del cielo = ambiente hemisférico (cielo arriba, suelo abajo).
	p.ambient_sky_contribution = 0.55

	p.tonemap_mode = Environment.TONE_MAPPER_ACES
	p.tonemap_exposure = 1.05
	p.tonemap_white = 6.0
	# Saturación neutra: con 1.18 la ropa (rojos, verdes) se veía chillona.
	p.saturation = 1.0
	p.contrast = 1.06
	p.brightness = 1.0

	# Glow desactivado: con intensidad 0.15 no cambia la imagen (diferencia media
	# 0.06/255) y costaba ~0.75 ms de GPU (~25 %). Ver docs/PERFORMANCE.md.
	p.glow_enabled = false
	p.glow_intensity = 0.15
	p.glow_strength = 0.9
	p.glow_bloom = 0.0
	p.glow_hdr_threshold = 1.3

	p.fog_enabled = true
	p.fog_color = Color("b9c9e0")
	p.fog_density = 0.0025
	p.fog_aerial_perspective = 0.15
	p.fog_sky_affect = 0.0

	# Luz de contra fría y suave, opuesta al sol: separa la silueta del fondo.
	p.rim_energy = 0.35
	p.rim_color = Color("c9dcff")
	p.rim_elevation_deg = 22.0
	p.rim_azimuth_offset_deg = 180.0

	p.ssao_enabled = false
	p.contact_ao_strength = 0.45
	p.contact_ao_height = 1.6
	return p
