// Contorno de tinta por casco invertido (segunda pasada, caras traseras).
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 ink : source_color = vec4(0.08, 0.07, 0.1, 1.0);
uniform float thickness = 0.018;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = ink.rgb;
}
