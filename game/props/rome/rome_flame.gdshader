shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// One flame on a card that always turns to the camera. Put it on a QuadMesh.

float wave(float x) {
	return sin(x) * 0.6 + sin(x * 2.3 + 1.7) * 0.4;
}

void vertex() {
	vec3 to = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	float scale = length(MODEL_MATRIX[1].xyz);
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + (right * VERTEX.x + vec3(0.0, VERTEX.y, 0.0)) * scale;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float seed = fract(dot(NODE_POSITION_WORLD, vec3(3.7, 1.3, 5.1))) * 40.0;
	float up = 1.0 - UV.y;
	float sway = wave(TIME * 5.0 + seed + up * 3.0) * 0.09 * up;
	float x = (UV.x - 0.5 + sway) * 2.0;
	float tall = 0.86 + 0.1 * wave(TIME * 7.0 + seed);
	float h = up / tall;
	float wide = 0.62 * pow(max(h, 0.001), 0.38) * pow(max(1.0 - h, 0.0), 0.8) * 1.6;
	float body = smoothstep(wide, wide * 0.35, abs(x)) * step(h, 1.0);
	float core = smoothstep(wide * 0.6, 0.0, abs(x)) * smoothstep(0.75, 0.15, h);
	ALBEDO = (mix(vec3(1.0, 0.30, 0.05), vec3(1.0, 0.68, 0.25), core) * 1.5 + core * vec3(0.8, 0.6, 0.3)) * body;
	ALPHA = body;
}
