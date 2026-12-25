shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A thread of smoke rising from the bottom of a tall sheet that turns to face the eye.

void vertex() {
	// Built from the camera's right alone: its back has no level part when it looks straight up, as reflections do.
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(cross(side, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float up = 1.0 - UV.y;
	float bend = sin(up * 9.0 - TIME * 1.3) * 0.16 * up + sin(up * 21.0 - TIME * 2.1) * 0.05 * up;
	float thread = exp(-pow((UV.x - 0.5 - bend) * mix(26.0, 7.0, up), 2.0));
	ALBEDO = vec3(0.72, 0.74, 0.78);
	ALPHA = thread * (1.0 - up) * smoothstep(0.0, 0.05, up) * 0.35;
}
