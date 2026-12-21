// Tinta: color plano en 3 bandas con una luz fija, achurado en la sombra.
// Sin iluminación del motor (unshaded): totalmente controlable y barato.
shader_type spatial;
render_mode unshaded;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shadow_tint : source_color = vec4(0.55, 0.52, 0.72, 1.0);
uniform vec3 light_dir = vec3(0.55, 0.75, 0.45);
uniform bool emissive = false;

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float ndl = dot(n, normalize(light_dir));
	vec3 c = albedo.rgb;
	if (!emissive) {
		if (ndl < -0.2) {
			c *= shadow_tint.rgb * 0.85;
			// Achurado diagonal en la sombra profunda.
			if (mod(FRAGCOORD.x + FRAGCOORD.y, 7.0) < 1.3) {
				c *= 0.55;
			}
		} else if (ndl < 0.3) {
			c *= mix(shadow_tint.rgb, vec3(1.0), 0.45);
		}
	}
	ALBEDO = c;
}
