shader_type spatial;
// Broken water where the overflow lands.
render_mode unshaded, shadows_disabled, depth_draw_never;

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
	vec2 at = vec2((UV.x - 0.5) * 4.4, UV.y * 3.2);
	float n = noise(at * 7.0 + vec2(0.0, -TIME * 1.6)) * 0.6 + noise(at * 17.0 + vec2(TIME * 0.7, -TIME * 2.4)) * 0.4;
	float near = exp(-abs(at.y - 0.45) * 1.7) * (1.0 - smoothstep(1.2, 2.2, abs(at.x)));
	ALBEDO = vec3(0.4, 0.35, 0.28);
	ALPHA = smoothstep(0.95 - near * 0.65, 1.15 - near * 0.5, n + near * 0.25) * (0.35 + 0.45 * strength);
}
