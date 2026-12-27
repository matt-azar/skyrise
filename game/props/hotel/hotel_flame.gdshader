shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, shadows_disabled;
// One card of a campfire. Cross a few of them.

uniform float seed = 0.0;
uniform float strength = 1.0;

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

void fragment() {
	float high = 1.0 - UV.y;
	float bend = (soft_noise(vec2(high * 2.6 - TIME * 2.4, seed)) - 0.5) * high * 0.7;
	float across = (UV.x - 0.5) * 2.0 + bend;
	float body = soft_noise(vec2(across * 2.6 + seed * 3.0, high * 3.2 - TIME * 3.1)) * 0.65 + soft_noise(vec2(across * 6.0 - seed, high * 7.0 - TIME * 5.2)) * 0.35;
	float outline = 1.0 - abs(across) * (1.15 + high * 1.4) - high * 0.92;
	float heat = clamp((outline + (body - 0.5) * 0.85) * 1.7, 0.0, 1.0) * smoothstep(0.0, 0.07, high) * strength;
	ALBEDO = vec3(1.0, 0.28, 0.05) * heat + vec3(1.0, 0.62, 0.2) * heat * heat * 1.6 + vec3(1.0, 0.9, 0.6) * pow(heat, 5.0);
	ALBEDO *= 0.9;
}
