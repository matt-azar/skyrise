shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Oil creeping over planks. `glint` is how well a lamp catches it.
uniform float amount = 1.0;
uniform float glint = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(5.0, 11.0);
	float wander = 0.5 + 0.22 * sin(UV.y * 5.0 + 1.0) * UV.y;
	float wide = mix(0.09, 0.34, UV.y) * (0.75 + 0.5 * noise(p * 1.3));
	float edge = 1.0 - abs(UV.x - wander) / wide;
	edge *= smoothstep(0.0, 0.05, UV.y) * smoothstep(1.0, 0.86, UV.y + 0.08 * noise(p));
	float film = noise(p * 0.8 + 3.0) * 1.6 + edge * 2.0 + dot(NORMAL, VIEW) * 1.5;
	vec3 colors = 0.5 + 0.5 * cos(6.283 * (film + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(vec3(0.05, 0.035, 0.018), (0.4 + 0.3 * colors) * vec3(0.34, 0.27, 0.17), 0.2 + 0.4 * glint);
	colors = mix(vec3(dot(colors, vec3(0.33))), colors, 0.5) * smoothstep(0.1, 0.7, edge);
	EMISSION = colors * vec3(1.0, 0.82, 0.55) * glint * 0.035;
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	ALPHA = smoothstep(0.0, 0.3, edge) * amount * (0.5 + 0.35 * glint);
}
