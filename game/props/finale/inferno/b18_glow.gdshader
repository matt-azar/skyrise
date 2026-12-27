shader_type spatial;
// Mist with light in it: behind Lucifer, and in the shaft of light from the stars.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.35, 0.55, 0.8);
uniform float strength = 1.0;
uniform float beam = 0.0; // 1 for a shaft that falls from above, 0 for a bank of mist.
uniform float drift = 0.02;

varying vec3 at;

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

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV - 0.5;
	float t = TIME * drift;
	float thick = cloud(UV * 3.0 + t) * 0.5 + cloud(UV * 7.0 - t * 1.4) * 0.3 + cloud(UV * 15.0 + t * 2.0) * 0.2;
	float shape;
	if (beam > 0.5) {
		float side = abs(p.x) / mix(0.13, 0.5, UV.y);
		shape = pow(max(1.0 - side * side, 0.0), 1.5) * smoothstep(0.04, 0.34, UV.y) * pow(abs(1.0 - UV.y), 0.55) * smoothstep(1.0, 0.8, UV.y);
		shape *= 0.55 + 0.9 * cloud(vec2(p.x / mix(0.13, 0.5, UV.y) * 5.0, t * 3.0));
	} else {
		shape = pow(max(1.0 - length(p * vec2(2.0, 2.0)), 0.0), 1.6);
	}
	ALBEDO = color * strength * shape * (0.45 + thick);
	ALPHA = 1.0;
}
