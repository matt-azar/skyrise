shader_type spatial;
render_mode unshaded, shadows_disabled;
// The city in the dish, brighter toward the roofs.

uniform float dim = 1.0;

varying float high;
varying float tall;

void vertex() {
	tall = length(MODEL_MATRIX[1].xyz);
	high = (VERTEX.y + 0.5) * tall;
	tall = NORMAL.y;
}

void fragment() {
	float k = clamp(high * 8.0, 0.0, 1.0);
	ALBEDO = mix(vec3(0.045, 0.03, 0.12), mix(vec3(0.34, 0.24, 0.72), vec3(0.95, 0.88, 1.0), k * k), sqrt(k)) * (0.6 + 0.4 * tall) * dim;
}
