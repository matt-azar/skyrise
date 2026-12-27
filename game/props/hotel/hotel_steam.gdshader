shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;
// Steam off a hot cup, on an upright card.

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	// Built from the camera's right alone: its back has no level part when it looks straight up, as reflections do.
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(cross(side, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float high = 1.0 - UV.y;
	float across = UV.x - 0.5 + (soft_noise(vec2(high * 3.0 - TIME * 0.5, 4.0)) - 0.5) * 0.7 * high;
	float wisp = soft_noise(vec2(across * 9.0, high * 4.0 - TIME * 0.7));
	ALBEDO = vec3(1.0, 0.97, 0.92);
	ALPHA = smoothstep(0.35, 0.8, wisp) * smoothstep(0.32, 0.0, abs(across)) * smoothstep(0.0, 0.12, high) * smoothstep(1.0, 0.35, high) * 0.3;
}
