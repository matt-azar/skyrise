shader_type spatial;
// Malebolge from above: ten ditches round a well, each with its own fire, and the bridges over them.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform float strength = 0.0;

varying vec2 p;

float grain(vec2 q) {
	vec3 a = fract(vec3(q.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float cloud(vec2 q) {
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i = floor(q);
	return mix(mix(grain(i), grain(i + vec2(1, 0)), f.x), mix(grain(i + vec2(0, 1)), grain(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	float r = length(p) + (cloud(p * 0.05) - 0.5) * 2.2 + (cloud(p * 0.31) - 0.5) * 0.7;
	float a = atan(p.y, p.x);
	float ring = (r - 16.0) / 10.5;
	float n = floor(ring);
	float inside = (fract(ring) - 0.5) * 2.0;
	float there = step(0.0, n) * step(n, 9.0);
	// The fires lie along the ditches, some thick, some nearly out.
	vec2 along = vec2(a * r, r * 1.6);
	float many = cloud(along * 0.05 + n * 31.0) * 0.7 + cloud(along * 0.17 + n * 11.0) * 0.3;
	float flames = cloud(p * 0.75 + vec2(TIME * 0.12, TIME * 0.25)) * 0.5 + cloud(p * 2.3 - vec2(0.0, TIME * 0.7)) * 0.5;
	float bed = exp(-inside * inside * 16.0);
	float spread = exp(-inside * inside * 5.0);
	float strong = smoothstep(0.25, 0.75, many) * (0.35 + 0.9 * grain(vec2(n, 3.0)));
	float lit = (bed * (0.05 + 3.2 * pow(smoothstep(0.50, 0.88, flames), 2.0)) + spread * 0.12) * (0.05 + strong * strong * 1.5) * there;
	// One bank of each is lit, and the ridge between is black.
	float bank = smoothstep(0.45, 0.62, inside) * smoothstep(0.95, 0.66, inside) * (0.4 + 0.6 * cloud(p * 1.1)) * 0.10 * (0.2 + strong) * there;
	// The bridges, dark across the light. They run in to the well.
	float spoke = abs(fract(a / 6.2832 * 6.0 + 0.05 * sin(n * 2.4)) - 0.5) * r * 6.2832 / 6.0;
	lit *= mix(0.03, 1.0, smoothstep(0.8, 1.5, spoke));
	vec3 color = mix(vec3(1.0, 0.24, 0.045), vec3(1.0, 0.62, 0.26), clamp(lit * 0.6, 0.0, 1.0)) * (lit * 1.9 + bank);
	float far = distance(CAMERA_POSITION_WORLD, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	ALBEDO = color * strength * exp(-far * 0.0050);
}
