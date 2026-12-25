shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// The warm air around a flame, always facing the eye. A small card, drawn many times.

varying float burns;

void vertex() {
	burns = INSTANCE_CUSTOM.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= length(MODEL_MATRIX[0].xyz) * burns;
}

void fragment() {
	float near = max(1.0 - length(UV - 0.5) * 2.0, 0.0);
	ALBEDO = vec3(1.0, 0.52, 0.20) * near * near * near * 0.8;
}
