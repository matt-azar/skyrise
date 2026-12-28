shader_type spatial;
// The candles of B12, one card for each. They burn low, and duck when a drop comes near.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

varying flat float own;

float wave(float x) {
	return sin(x) * 0.6 + sin(x * 2.3 + 1.7) * 0.4;
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	own = fract(dot(at, vec3(3.7, 1.3, 5.1))) * 40.0;
	vec2 to = CAMERA_POSITION_WORLD.xz - at.xz;
	vec2 right = vec2(to.y, -to.x) / max(length(to), 0.01);
	float grow = 1.0 + smoothstep(6.0, 25.0, length(to)) * 0.7;
	at += (vec3(right.x, 0.0, right.y) * VERTEX.x + vec3(0.0, VERTEX.y, 0.0)) * grow;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * vec2(0.16, 0.2) - vec2(0.0, 0.06); // Meters from the wick.
	float up = clamp(p.y / 0.062, 0.0, 1.0);
	float x = (p.x / 0.038 + wave(TIME * 4.4 + own + up * 3.0) * 0.08 * up) * 2.0;
	float duck = smoothstep(0.55, 1.0, sin(TIME * (0.7 + fract(own) * 0.5) + own * 3.0)) * 0.35;
	float h = up / (0.86 + 0.1 * wave(TIME * 6.1 + own) - duck);
	float wide = 0.99 * pow(max(h, 0.001), 0.38) * pow(max(1.0 - h, 0.0), 0.8);
	float body = smoothstep(wide, wide * 0.35 - 0.001, abs(x)) * step(h, 1.0) * step(0.0, p.y);
	float core = smoothstep(max(wide * 0.6, 0.001), 0.0, abs(x)) * smoothstep(0.75, 0.15, h);
	vec2 q = (p - vec2(0.0, 0.026)) / 0.07;
	float halo = max(exp(-dot(q, q) * 3.2) - 0.02, 0.0) * (0.13 - 0.05 * duck);
	ALBEDO = (mix(vec3(1.0, 0.36, 0.07), vec3(1.0, 0.74, 0.34), core) * 2.4 + core * vec3(1.6, 1.2, 0.7)) * body + vec3(1.0, 0.45, 0.13) * halo;
	ALPHA = 1.0;
}
