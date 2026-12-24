shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Fire drawn on crossed sheets: noise that climbs, thinner toward the top.
uniform float strength = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float up = 1.0 - UV.y;
	vec2 p = vec2(UV.x * 4.0 + seed, up * 2.6 - TIME * 1.9);
	float n = noise(p) * 0.6 + noise(p * 2.3 + 5.0) * 0.3 + noise(p * 4.7) * 0.1;
	float x = abs(UV.x - 0.5 + (n - 0.5) * 0.3 * up) * 2.0;
	float body = (1.0 - x * x) * (1.15 - up / max(strength, 0.01)) - (1.0 - n) * (0.35 + up * 0.75);
	float heat = smoothstep(0.0, 0.5, body) * smoothstep(0.0, 0.08, up + 0.03);
	ALBEDO = mix(vec3(0.75, 0.1, 0.01), vec3(1.0, 0.4, 0.07), smoothstep(0.2, 0.9, heat)) * heat * 0.6;
	ALPHA = heat;
}
