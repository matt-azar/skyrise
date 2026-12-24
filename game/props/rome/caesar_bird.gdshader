shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A bird far overhead: a flat shape whose wings beat.
uniform float clock = 0.0;

void vertex() {
	float beat = sin(clock * 9.0 + float(INSTANCE_ID) * 1.9);
	VERTEX.y += abs(VERTEX.x) * (0.25 + 0.75 * beat) * 0.8;
}

void fragment() {
	ALBEDO = vec3(0.004, 0.005, 0.009);
}
