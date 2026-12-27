shader_type spatial;
// A sheet of falling water. uv.y runs from the lip to the pool.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float strength = 0.5;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	float y = sqrt(UV.y);
	float threads = noise(vec2(UV.x * 46.0, y * 3.0 - TIME * 2.6)) * 0.6 + noise(vec2(UV.x * 110.0, y * 7.0 - TIME * 4.2)) * 0.4;
	float gaps = noise(vec2(UV.x * 9.0, y * 0.8 - TIME * 0.5));
	float body = smoothstep(0.75 - strength * 0.6, 1.1 - strength * 0.35, threads * 0.75 + gaps * 0.6);
	body = mix(0.35 * strength + 0.12, 1.0, body) * smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x);
	ALBEDO = mix(vec3(0.02, 0.026, 0.022), vec3(0.42, 0.36, 0.28), threads * body * (0.35 + 0.65 * UV.y));
	ALPHA = clamp(body * 0.8, 0.0, 0.85);
}
