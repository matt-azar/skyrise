shader_type spatial;
// A puff from a thruster: there for a blink, spreading at once.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform float power = 0.0;

varying float far;

void vertex() {
	far = UV.y;
}

void fragment() {
	float rim = pow(abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = vec3(0.75, 0.78, 0.85) * rim * pow(1.0 - far, 1.6) * power * 0.55;
}
