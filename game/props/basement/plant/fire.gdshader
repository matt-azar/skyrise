shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The inside of a furnace: a bed of coals with flames drawn up over it.

uniform float strength : hint_range(0.0, 1.0) = 0.7;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 at = vec2(UV.x * 6.0, (1.0 - UV.y) * 4.0);
	float rise = TIME * 2.6;
	float flame = noise(at * vec2(1.6, 0.8) - vec2(0.0, rise)) * 0.6 + noise(at * vec2(3.4, 1.7) - vec2(3.0, rise * 1.7)) * 0.4;
	float height = 1.0 - UV.y;
	flame = clamp(flame * 1.7 - height * (1.75 - strength), 0.0, 1.0);
	float coals = noise(at * 2.4 + 7.0) * (0.75 + 0.25 * sin(TIME * 1.3 + at.x * 3.0));
	float bed = smoothstep(0.42, 0.2, height + 0.1 * noise(at * 2.0)) * coals;
	float heat = max(flame, bed) * mix(0.35, 1.0, strength);
	vec3 color = mix(vec3(0.03, 0.004, 0.0), vec3(1.0, 0.16, 0.01), smoothstep(0.0, 0.35, heat));
	color = mix(color, vec3(1.0, 0.62, 0.12), smoothstep(0.3, 0.7, heat));
	color = mix(color, vec3(1.0, 0.95, 0.7), smoothstep(0.65, 1.0, heat));
	ALBEDO = color * (1.0 + heat * 2.6);
}
