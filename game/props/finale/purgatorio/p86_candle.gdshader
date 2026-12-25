shader_type spatial;
// The flame of a candlestick, "far brighter than the moon". It turns to face the eye.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float bright = 1.0;

varying float moment;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	moment = root.x * 3.1 + root.z * 1.7;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - root) + vec3(1e-12));
	vec3 there = root + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(there, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float t = TIME + moment;
	p.x += (sin(p.y * 7.0 - t * 5.0) * 0.022 + sin(p.y * 13.0 - t * 8.3) * 0.012) * p.y * 2.0;
	float up = (p.y - 0.16) / (0.62 + 0.03 * sin(t * 6.1));
	float wide = 0.105 * sqrt(clamp(up, 0.0, 1.0)) * pow(clamp(1.0 - up, 0.0, 1.0), 0.75) * 2.2;
	float body = smoothstep(wide + 0.012, wide * 0.35, abs(p.x)) * step(0.0, up) * step(up, 1.0);
	float halo = exp(-dot(vec2(p.x, (p.y - 0.42) * 0.75), vec2(p.x, (p.y - 0.42) * 0.75)) * 34.0);
	halo *= smoothstep(0.5, 0.36, abs(UV.x - 0.5)) * smoothstep(0.5, 0.36, abs(UV.y - 0.5));
	vec3 color = mix(vec3(1.0, 0.45, 0.10), vec3(1.0, 0.86, 0.55), body) * body * 5.5 + vec3(1.0, 0.55, 0.20) * halo * 0.55;
	ALBEDO = color * bright;
}
