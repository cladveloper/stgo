// Plastilina: superficie abollada (desplazamiento por ruido), moteado y
// huellas finas; mate, sin brillo.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(0.8, 0.6, 0.5, 1.0);
uniform float lump = 0.022;
uniform float lump_freq = 5.0;
uniform float mottling = 0.07;

varying vec3 world_p;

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
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = (noise(wp * lump_freq) - 0.5) * 2.0 + (noise(wp * lump_freq * 2.7) - 0.5) * 0.7;
	VERTEX += NORMAL * n * lump;
	world_p = wp;
}

void fragment() {
	float m = noise(world_p * 38.0);
	float f = noise(world_p * 7.0);
	// Huellas: anillos finos deformados por ruido, muy sutiles.
	float print = sin((length(world_p.xz * 60.0) + f * 6.0)) * 0.5 + 0.5;
	ALBEDO = albedo.rgb * (1.0 + (m - 0.5) * mottling * 2.0 + (f - 0.5) * mottling - print * 0.025);
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
