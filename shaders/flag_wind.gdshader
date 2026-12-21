shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform float wind_speed = 3.2;
uniform float wind_strength = 0.35;
uniform float wave_freq = 4.5;
uniform float phase_offset = 0.0;

void vertex() {
	// UV.x = 0 en el mástil (fijo), UV.x = 1 en el borde libre (máximo movimiento).
	float pin = clamp(UV.x, 0.0, 1.0);
	float t = TIME * wind_speed + phase_offset;
	float wave1 = sin(t - UV.x * wave_freq + UV.y * 1.4);
	float wave2 = cos(t * 1.37 - UV.x * (wave_freq * 1.7)) * 0.35;
	float sway = (wave1 + wave2) * wind_strength * (pin * pin);
	VERTEX.z += sway;
	VERTEX.y += sin(t * 0.9 - UV.x * 3.0) * wind_strength * 0.18 * pin;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
}
