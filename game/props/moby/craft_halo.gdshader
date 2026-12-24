shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Warm air around a flame, always facing the eye.
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float scale = length(MODEL_MATRIX[0].xyz);
	VERTEX *= scale;
}

void fragment() {
	float near = max(1.0 - length(UV - 0.5) * 2.0, 0.0);
	ALBEDO = vec3(1.0, 0.52, 0.2) * near * near * near * 0.35;
}
