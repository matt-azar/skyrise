shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Tongues of flame on a flat sheet. A few crossed sheets make a fire.

instance uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float up = TIME * 1.7;
	float bend = (noise(vec2(at.x * 1.5 + seed, at.y * 2.0 - up)) - 0.5) * at.y * 1.1;
	float tongue = noise(vec2(at.x * 4.0 + seed * 2.0, at.y * 2.6 - up * 1.5)) * 0.65 + noise(vec2(at.x * 9.0 - seed, at.y * 5.0 - up * 2.4)) * 0.35;
	float body = (1.0 - pow(abs(at.x + bend), 1.6) * 1.5) - at.y * 1.25;
	float heat = clamp(body + (tongue - 0.45) * 1.3, 0.0, 1.0) * smoothstep(0.0, 0.06, at.y) * smoothstep(1.0, 0.75, abs(at.x));
	ALBEDO = mix(vec3(0.9, 0.16, 0.02), vec3(1.0, 0.78, 0.32), smoothstep(0.25, 0.8, heat)) * smoothstep(0.04, 0.4, heat) * 0.75;
}
