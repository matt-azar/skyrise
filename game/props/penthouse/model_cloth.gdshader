shader_type spatial;
render_mode cull_disabled;
// Washing on a line: still at the top, moving at the hem.

uniform vec3 tint : source_color = vec3(0.8, 0.78, 0.72);
varying float fold;

void vertex() {
	float drop = clamp(-VERTEX.y / 1.2, 0.0, 1.0);
	float x = (MODEL_MATRIX * vec4(VERTEX, 1.0)).x;
	fold = sin(x * 5.0 + TIME * 1.7) * 0.6 + sin(x * 11.0 - TIME * 2.3) * 0.4;
	VERTEX.z += fold * 0.16 * drop + sin(TIME * 0.8 + x) * 0.2 * drop;
}

void fragment() {
	ALBEDO = tint * (0.85 + 0.15 * fold);
	ROUGHNESS = 0.9;
	EMISSION = tint * 0.05;
}
