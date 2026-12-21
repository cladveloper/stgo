extends Resource
## Todos los parámetros de iluminación de una escena en un solo recurso.
## Lo aplica `lighting_rig.gd`; los presets están en `lighting_presets.gd`.
## Detalle de cada parámetro en docs/LIGHTING.md.

@export var display_name := "custom"

@export_group("Sol")
@export var sun_color := Color("ffd59c")
@export var sun_energy := 1.2
## Altura del sol sobre el horizonte. Bajo = sombras largas.
@export_range(5, 90) var sun_elevation_deg := 30.0
## Rotación horizontal del sol (0 = alumbra hacia -Z).
@export_range(-180, 180) var sun_azimuth_deg := 62.0

@export_group("Luz de contra")
## Direccional sin sombra desde atrás que separa la silueta del fondo. 0 = apagada.
@export var rim_energy := 0.0
@export var rim_color := Color("c9dcff")
@export_range(5, 90) var rim_elevation_deg := 25.0
## Azimut relativo al sol (180 = opuesta al sol).
@export_range(-180, 180) var rim_azimuth_offset_deg := 180.0

@export_group("Sombras")
@export var shadow_mode := DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
@export var shadow_max_distance := 90.0
@export var shadow_blur := 1.0
@export var shadow_bias := 0.03
@export var shadow_normal_bias := 1.0
## RenderingServer.ShadowQuality: 0 dura ... 5 ultra. Global para todas las luces direccionales.
@export_range(0, 5) var shadow_filter_quality := 2

@export_group("Cielo")
@export var sky_zenith_color := Color(0.33, 0.55, 0.74)
@export var sky_horizon_color := Color(0.74, 0.83, 0.86)
@export var sky_cloud_color := Color(0.95, 0.94, 0.90)

@export_group("Ambiente")
@export var ambient_source := Environment.AMBIENT_SOURCE_COLOR
@export var ambient_color := Color("b9c6d4")
@export var ambient_energy := 0.55
## Solo con AMBIENT_SOURCE_SKY: 1 = solo cielo, 0 = solo ambient_color.
@export_range(0, 1) var ambient_sky_contribution := 1.0

@export_group("Tonemap y color")
@export var tonemap_mode := Environment.TONE_MAPPER_FILMIC
@export var tonemap_exposure := 1.0
@export var tonemap_white := 1.0
@export var saturation := 1.08
@export var contrast := 1.0
@export var brightness := 1.0

@export_group("Glow")
@export var glow_enabled := false
@export var glow_intensity := 0.3
@export var glow_strength := 0.8
@export var glow_bloom := 0.0
@export var glow_hdr_threshold := 1.0

@export_group("Niebla")
@export var fog_enabled := true
@export var fog_color := Color("c8d4dc")
@export var fog_density := 0.004
@export_range(0, 1) var fog_aerial_perspective := 0.0
@export_range(0, 1) var fog_sky_affect := 0.0

@export_group("Oclusión")
## SSAO de pantalla. Solo funciona en Forward+; el renderer Mobile lo ignora.
@export var ssao_enabled := false
## Oscurecimiento de contacto en el shader low poly (base de muros, piernas).
@export_range(0, 1) var contact_ao_strength := 0.0
## Altura (m) sobre el suelo hasta donde llega el oscurecimiento de contacto.
@export var contact_ao_height := 1.5
