// Madera tallada y pintada: vetas por anillos en coordenadas locales de cada
// pieza (siguen el eje de la pieza, como una talla real). La pintura deja ver
// la veta con menos intensidad.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(0.7, 0.5, 0.3, 1.0);
uniform float grain = 0.35;
uniform float ring_freq = 26.0;
uniform float roughness = 0.65;
uniform bool emissive = false;

varying vec3 lp;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float r = length(lp.xz) * ring_freq + noise(lp * 6.0) * 3.0 + lp.y * 2.0;
	float g = smoothstep(0.25, 0.75, fract(r));
	vec3 c = mix(albedo.rgb, albedo.rgb * 0.68, g * grain);
	ALBEDO = c;
	ROUGHNESS = roughness;
	if (emissive) {
		EMISSION = albedo.rgb * 1.5;
	}
}
