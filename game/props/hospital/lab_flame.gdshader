shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
// A burner's flame: a pale cone inside a blue one. It always faces the viewer.

void vertex() {
	vec3 way = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	way.y = 0.0;
	way = normalize(way);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), way));
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	p.x += 0.05 * sin(TIME * 17.0 + p.y * 7.0) * p.y;
	float tall = 0.94 + 0.05 * sin(TIME * 11.0) * sin(TIME * 7.3);
	float outer = 0.5 * pow(max(1.0 - p.y / tall, 0.0), 0.55) * smoothstep(-0.05, 0.12, p.y + 0.05);
	float inner = 0.3 * max(1.0 - p.y / (tall * 0.52), 0.0);
	float a = smoothstep(outer, outer * 0.35, abs(p.x)) * step(p.y, tall);
	float core = smoothstep(inner, inner * 0.7, abs(p.x)) * step(p.y, tall * 0.52);
	float skin = smoothstep(0.08, 0.0, abs(abs(p.x) - inner)) * step(p.y, tall * 0.5);
	vec3 c = vec3(0.06, 0.16, 0.62) * a + vec3(0.12, 0.5, 0.75) * core * 0.35 + vec3(0.35, 0.8, 1.0) * skin * 0.9;
	ALBEDO = c * 1.5;
	ALPHA = 1.0;
}
