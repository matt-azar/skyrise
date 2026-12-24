shader_type spatial;
// The lens of a lamp under water.
render_mode unshaded, shadows_disabled;

uniform float power = 1.0;

void fragment() {
	float ridge = 0.9 + 0.1 * sin(VERTEX.y * 260.0);
	ALBEDO = mix(vec3(0.30, 0.40, 0.42), vec3(2.6, 3.3, 3.5), power) * ridge;
}
