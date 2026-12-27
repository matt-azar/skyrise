shader_type spatial;
// The storm above the shaft: clouds that wind into its middle, with light behind them.
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 dark : source_color = vec3(0.25, 0.19, 0.35);
uniform vec3 bright : source_color = vec3(0.87, 0.83, 1.0);
uniform float strength = 1.0;
uniform float turned = 0.0;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) + 0.001;
	float turn = log(max(r, 1e-6)) * 2.4 + turned * 1.1;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	vec2 polar = vec2(q.x / r * 3.0, q.y / r * 3.0);
	float thick = cloud(polar * 1.6 + r * 5.0) * 0.55 + cloud(polar * 3.7 - r * 9.0) * 0.3 + cloud(q * 19.0) * 0.15;
	float light = smoothstep(0.75, 0.0, r) * 1.6 + smoothstep(0.35, 0.8, 1.0 - thick) * 0.7;
	vec3 color = mix(dark, bright, clamp(light * (1.15 - thick), 0.0, 1.0));
	ALBEDO = strength * color * (0.5 + 2.2 * light * light * (1.1 - thick));
}
