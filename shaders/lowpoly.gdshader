// Sombreado facetado tipo "low poly pintado":
// - normal plana por triángulo (derivadas de pantalla)
// - variación de tono por triángulos en espacio mundo, como pinceladas
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform float jitter = 0.07;      // variación por triángulo del patrón
uniform float face_jitter = 0.05; // variación por cara de la malla
uniform float cell_size = 1.6;    // tamaño de los triángulos del patrón (m)

// Oscurecimiento de contacto barato (en vez de SSAO), controlado por LightingRig.
global uniform float contact_ao_strength;
global uniform float contact_ao_height;

varying vec3 world_pos;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	NORMAL = n;

	// Proyección planar según el eje dominante de la normal en mundo.
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 an = abs(wn);
	vec2 uv;
	if (an.y > max(an.x, an.z)) {
		uv = world_pos.xz;
	} else if (an.x > an.z) {
		uv = world_pos.zy;
	} else {
		uv = world_pos.xy;
	}
	uv /= cell_size;
	uv = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * uv;
	uv.x += uv.y * 0.5;

	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float upper = step(1.0, f.x + f.y);
	float h = hash13(vec3(cell, upper * 7.0 + 1.0));
	float hf = hash13(floor(wn * 8.0) + vec3(3.1));

	float v = (h - 0.5) * 2.0 * jitter + (hf - 0.5) * 2.0 * face_jitter;
	vec3 c = albedo.rgb * (1.0 + v);
	// leve deriva cálida/fría, como pintura
	c += vec3(0.015, 0.008, -0.015) * (h - 0.5) * 2.0;
	ALBEDO = clamp(c, 0.0, 1.0);

	// Caras no horizontales cerca del suelo se oscurecen (base de muros, piernas).
	float side_mask = 1.0 - smoothstep(0.55, 0.9, wn.y);
	float near_ground = 1.0 - smoothstep(0.0, contact_ao_height, world_pos.y);
	AO = 1.0 - contact_ao_strength * side_mask * near_ground;
	AO_LIGHT_AFFECT = 0.35;
}
