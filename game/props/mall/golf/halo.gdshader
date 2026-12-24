shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Light spilled on the carpet around painted edges.
uniform float power = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb * COLOR.a * COLOR.a * power;
}
