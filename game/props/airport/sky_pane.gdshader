shader_type spatial;
render_mode unshaded, fog_disabled;
// A pane that is only a lit sheet: a sky from top to bottom, with slow cloud in it.

uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform float glow = 1.0;

float chance(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	float c = cloud(UV * vec2(2.0, 6.0) + vec2(TIME * 0.02, 0.0)) * 0.6 + cloud(UV * vec2(5.0, 13.0) + vec2(TIME * 0.03, 3.0)) * 0.4;
	vec3 sky = mix(top, low, smoothstep(0.0, 1.0, UV.y));
	sky = mix(sky, low * 1.1, smoothstep(0.45, 0.8, c) * 0.35 * UV.y);
	ALBEDO = sky * glow;
}
