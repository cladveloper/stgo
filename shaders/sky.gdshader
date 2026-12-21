// Cielo estilizado: degradado facetado suave, franja dorada hacia el sol
// y halo solar. Las nubes son geometría aparte (scripts/sky/cloud_layer.gd).
shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.33, 0.55, 0.74);
uniform vec3 mid_color : source_color = vec3(0.45, 0.70, 0.90);
uniform vec3 horizon_color : source_color = vec3(0.74, 0.83, 0.86);
uniform vec3 golden_color : source_color = vec3(1.0, 0.80, 0.52);
uniform vec3 ground_color : source_color = vec3(0.62, 0.56, 0.44);
uniform float golden_strength = 0.55; // franja cálida en el horizonte
uniform float sun_glow = 0.35;        // intensidad del halo solar
uniform float sky_facets = 9.0;       // triángulos por radián del fondo
uniform float sky_jitter = 0.025;     // variación de tono por triángulo del fondo

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Centro del triángulo (grilla sesgada) que contiene p; id = hash del triángulo.
vec2 tri_center(vec2 p, float scale, out float id) {
	vec2 q = p * scale;
	q.x += q.y * 0.5;
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float up = step(1.0, f.x + f.y);
	vec2 c = cell + mix(vec2(1.0 / 3.0), vec2(2.0 / 3.0), up);
	c.x -= c.y * 0.5;
	id = hash12(cell + up * 17.0);
	return c / scale;
}

vec3 sky_gradient(float el, float facing) {
	vec3 c = mix(horizon_color, mid_color, smoothstep(0.0, 0.22, el));
	c = mix(c, zenith_color, smoothstep(0.15, 0.95, el));
	float warm = (1.0 - smoothstep(0.0, 0.22, el)) * golden_strength * (0.35 + 0.65 * facing);
	return mix(c, golden_color, warm);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float az = atan(d.z, d.x);
	float el = asin(clamp(d.y, -1.0, 1.0));

	vec3 L = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.5, 0.45, 0.5));
	float sun_az = atan(L.z, L.x);

	// Fondo: degradado evaluado por triángulo, variación muy sutil.
	float id;
	vec2 c = tri_center(vec2(az, max(el, 0.0)), sky_facets, id);
	float facing = 0.5 + 0.5 * cos(c.x - sun_az);
	vec3 col = sky_gradient(c.y, facing) * (1.0 + (id - 0.5) * 2.0 * sky_jitter);

	// Halo y disco solar (suaves, sin facetas).
	float s = max(dot(d, L), 0.0);
	col += golden_color * (pow(s, 6.0) * 0.5 + pow(s, 48.0)) * sun_glow;
	col = mix(col, vec3(1.0, 0.95, 0.82) * 1.6, smoothstep(0.9990, 0.9994, s));

	col = mix(col, ground_color, smoothstep(0.0, -0.12, d.y));
	COLOR = col;
}
