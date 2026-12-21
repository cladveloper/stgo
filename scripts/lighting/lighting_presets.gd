extends RefCounted
## Presets de iluminación. `cinematic` es el día por defecto ("Santiago azul sin
## quemar", lo usan el juego y el exportador); `cinematic_anterior` guarda el día
## previo, quemado, para volver; `golden_hour` y `atardecer_rosado` son momentos
## seleccionables con --lighting=<preset>; `legacy` es la iluminación original.

const Profile := preload("res://scripts/lighting/lighting_profile.gd")


static func by_name(preset: String) -> Resource:
	match preset:
		"legacy":
			return legacy()
		"cinematic_anterior":
			return cinematic_anterior()
		"golden_hour":
			return golden_hour()
		"atardecer_rosado":
			return atardecer_rosado()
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


## Día claro santiaguino, "Santiago azul sin quemar": cielo azul profundo, luz
## dura de valle, sombras claramente azules y neblina azul sobre la cordillera.
## El azul es intencional (identidad de Santiago); lo que se evita es el blanco
## quemado: fachadas crema se leen crema y veredas gris piedra.
static func cinematic() -> Resource:
	var p := Profile.new()
	p.display_name = "cinematic"

	p.sun_color = Color("ffe2b4")
	p.sun_energy = 1.38
	p.sun_elevation_deg = 40.0
	p.sun_azimuth_deg = 65.0

	p.shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	p.shadow_max_distance = 160.0
	p.shadow_blur = 1.5
	p.shadow_filter_quality = 2

	p.sky_zenith_color = Color(0.06, 0.34, 0.78)
	p.sky_horizon_color = Color(0.46, 0.74, 0.95)
	p.sky_cloud_color = Color(1.0, 0.99, 0.97)

	p.ambient_source = Environment.AMBIENT_SOURCE_SKY
	p.ambient_color = Color("5c88d8")
	p.ambient_energy = 0.5
	p.ambient_sky_contribution = 0.65

	p.tonemap_mode = Environment.TONE_MAPPER_ACES
	p.tonemap_exposure = 0.95
	p.tonemap_white = 6.0
	# Saturación casi neutra: con 1.15–1.18 la ropa y la pintura (rojos, verdes)
	# se veían chillonas; el azul lo pone el cielo, no la saturación global.
	p.saturation = 1.05
	p.contrast = 1.05
	p.brightness = 1.0

	p.glow_enabled = false
	p.glow_intensity = 0.15
	p.glow_strength = 0.9
	p.glow_bloom = 0.0
	p.glow_hdr_threshold = 1.3

	p.fog_enabled = true
	p.fog_color = Color("7fb0eb")
	p.fog_density = 0.00075
	p.fog_aerial_perspective = 0.25
	p.fog_sky_affect = 0.0

	# Luz de contra fría y suave para separar siluetas.
	p.rim_energy = 0.22
	p.rim_color = Color("b8d6ff")
	p.rim_elevation_deg = 24.0
	p.rim_azimuth_offset_deg = 180.0

	p.ssao_enabled = false
	p.contact_ao_strength = 0.45
	p.contact_ao_height = 1.6
	return p


## Día anterior (hasta 2026-12-21): mismo cielo y ambiente azul, pero sol 1.48,
## exposición 1.06, contraste 1.12 y saturación 1.15 queman fachadas y veredas.
## Se conserva para volver o comparar (--lighting=cinematic_anterior).
static func cinematic_anterior() -> Resource:
	var p := Profile.new()
	p.display_name = "cinematic_anterior"

	p.sun_color = Color("fff0d6")
	p.sun_energy = 1.48
	p.sun_elevation_deg = 42.0
	p.sun_azimuth_deg = 65.0

	p.shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	p.shadow_max_distance = 160.0
	p.shadow_blur = 1.5
	p.shadow_filter_quality = 2

	p.sky_zenith_color = Color(0.06, 0.34, 0.78)
	p.sky_horizon_color = Color(0.46, 0.74, 0.95)
	p.sky_cloud_color = Color(1.0, 0.99, 0.97)

	p.ambient_source = Environment.AMBIENT_SOURCE_SKY
	p.ambient_color = Color("5c88d8")
	p.ambient_energy = 0.68
	p.ambient_sky_contribution = 0.65

	p.tonemap_mode = Environment.TONE_MAPPER_ACES
	p.tonemap_exposure = 1.06
	p.tonemap_white = 6.0
	p.saturation = 1.15
	p.contrast = 1.12
	p.brightness = 1.0

	p.glow_enabled = false
	p.glow_intensity = 0.15
	p.glow_strength = 0.9
	p.glow_bloom = 0.0
	p.glow_hdr_threshold = 1.3

	p.fog_enabled = true
	p.fog_color = Color("7fb0eb")
	p.fog_density = 0.00075
	p.fog_aerial_perspective = 0.25
	p.fog_sky_affect = 0.0

	# Luz de contra fría y suave para separar siluetas.
	p.rim_energy = 0.30
	p.rim_color = Color("b8d6ff")
	p.rim_elevation_deg = 24.0
	p.rim_azimuth_offset_deg = 180.0

	p.ssao_enabled = false
	p.contact_ao_strength = 0.45
	p.contact_ao_height = 1.6
	return p


## Golden hour de tarde: sol bajo dorado desde el oeste-suroeste
## (diciembre), sombras largas azuladas, fachadas y cordillera encendidas.
static func golden_hour() -> Resource:
	var p: Resource = cinematic()
	p.display_name = "golden_hour"
	p.sun_color = Color("ffa955")
	p.sun_energy = 2.1
	p.sun_elevation_deg = 12.0
	p.sun_azimuth_deg = -65.0
	p.shadow_max_distance = 200.0
	p.sky_zenith_color = Color(0.12, 0.33, 0.72)
	p.sky_horizon_color = Color(0.98, 0.78, 0.55)
	p.sky_cloud_color = Color(1.0, 0.86, 0.66)
	p.ambient_color = Color("6a7fc4")
	p.ambient_energy = 0.42
	p.ambient_sky_contribution = 0.5
	p.fog_color = Color("e8c6a0")
	p.rim_color = Color("9fb6ff")
	p.rim_energy = 0.2
	return p


## Arrebol santiaguino: sol recién rozando el horizonte, cielo rosado
## abajo y azul violáceo arriba, cordillera rosada y ambiente frío violáceo.
static func atardecer_rosado() -> Resource:
	var p: Resource = cinematic()
	p.display_name = "atardecer_rosado"
	p.sun_color = Color("ff8f86")
	p.sun_energy = 1.1
	p.sun_elevation_deg = 4.0
	p.sun_azimuth_deg = -65.0
	p.shadow_max_distance = 200.0
	p.sky_zenith_color = Color(0.20, 0.24, 0.55)
	p.sky_horizon_color = Color(0.98, 0.58, 0.66)
	p.sky_cloud_color = Color(1.0, 0.70, 0.78)
	p.ambient_color = Color("7a6cb8")
	p.ambient_energy = 0.7
	p.ambient_sky_contribution = 0.55
	p.tonemap_exposure = 1.12
	p.fog_color = Color("c99ab8")
	p.rim_color = Color("8f8cff")
	p.rim_energy = 0.15
	return p
