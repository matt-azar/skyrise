shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// The ground beside those who lie on it gets less light. COLOR.a says how much less.

void fragment() {
	ALBEDO = vec3(0.012, 0.008, 0.006);
	ALPHA = clamp(COLOR.a, 0.0, 1.0);
}
