shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled, fog_disabled;
// Where a puppet stood in the last frame, seen faintly in the finder.

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(0.62, 0.86, 1.0);
	ALPHA = 0.1 + 0.5 * pow(edge, 1.8);
}
