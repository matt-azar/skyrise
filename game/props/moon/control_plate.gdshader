shader_type spatial;
// A glass plate taken with the telescope. The picture comes up as it develops.

#include "res://game/props/moon/control_sky.gdshaderinc"

uniform float developed = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * vec2(1.0, -1.0);
	vec3 seen = min(sky_at(p), vec3(1.0));
	float shade = pow(dot(seen, vec3(0.32, 0.5, 0.18)), 0.75);
	float speck = hash21(floor(UV * 420.0));
	shade = clamp(shade + (speck - 0.5) * 0.05, 0.0, 1.0);
	vec3 blank = vec3(0.60, 0.58, 0.50);
	vec3 print = mix(vec3(0.045, 0.042, 0.038), vec3(0.90, 0.88, 0.80), shade);
	float rises = smoothstep(0.0, 1.0, developed * 1.4 - (1.0 - shade) * 0.4);
	vec3 color = mix(blank, print, rises);
	vec2 edge = step(vec2(0.94), abs(p));
	color = mix(color, vec3(0.80, 0.79, 0.72), max(edge.x, edge.y));
	ALBEDO = color;
	EMISSION = color * 0.12;
	ROUGHNESS = 0.25;
}
