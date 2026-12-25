shader_type spatial;
// What is seen in an open doorway: darkness with slow smoke in it, in the level's own light.
render_mode unshaded;
#include "res://game/finale/finale_grain.gdshaderinc"

global uniform vec4 finale_sky;
global uniform vec4 finale_ground;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(p), grain(p + vec2(1, 0)), f.x), mix(grain(p + vec2(0, 1)), grain(p + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(2.0, 3.4);
	float smoke = cloud(p + vec2(0.0, TIME * 0.18) + cloud(p * 2.0 - TIME * 0.1)) * 0.65 + cloud(p * 2.7 + vec2(TIME * 0.1, TIME * 0.3)) * 0.35;
	vec2 edge = abs(UV * 2.0 - 1.0);
	float middle = (1.0 - edge.x * edge.x) * (1.0 - edge.y * edge.y);
	ALBEDO = (finale_sky.rgb + finale_ground.rgb) * smoothstep(0.35, 0.9, smoke) * middle * 0.5;
}
