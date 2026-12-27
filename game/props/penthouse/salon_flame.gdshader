shader_type spatial;
// Gas flames on an upright card: a few tongues of fire that never repeat.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float seed = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float tongues = 5.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(cell), hash(floor(cell + vec2(1, 0) + 0.5)), at.x),
			mix(hash(floor(cell + vec2(0, 1) + 0.5)), hash(floor(cell + vec2(1, 1) + 0.5)), at.x), at.y);
}

void fragment() {
	float up = 1.0 - UV.y;
	float time = TIME * 1.7 + seed * 13.0;
	float sway = (noise(vec2(UV.x * 4.0 + seed, up * 2.5 - time)) - 0.5) * 0.22 * up;
	float x = UV.x + sway;
	// Each tongue has its own height, which keeps changing.
	float row = x * tongues;
	float height = mix(0.35, 1.0, noise(vec2(floor(row) * 3.1 + seed, time * 0.6)));
	float across = abs(fract(row) - 0.5) * 2.0;
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.x);
	float body = height * strength * edge * (1.0 - across * across * 0.65);
	float lick = noise(vec2(row * 2.0, up * 5.0 - time * 2.6)) * 0.3;
	float heat = smoothstep(0.0, 0.5, body - up - lick * up * 1.6);
	vec3 color = mix(vec3(0.9, 0.16, 0.02), vec3(1.0, 0.62, 0.2), heat);
	color = mix(color, vec3(0.12, 0.25, 0.9), smoothstep(0.1, 0.0, up) * 0.7); // Gas burns blue at the root.
	ALBEDO = color * heat * 2.4;
	ALPHA = heat * smoothstep(0.0, 0.03, up);
}
