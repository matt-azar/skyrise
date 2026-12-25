shader_type spatial;
// Draws nothing, but keeps the far fingers of the hand from showing through the near ones.
render_mode unshaded, blend_add, depth_draw_always, fog_disabled, shadows_disabled, cull_back;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
