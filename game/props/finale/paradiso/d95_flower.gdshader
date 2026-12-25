shader_type spatial;
// The flowers on both banks. They open as the river passes, and stand round the lake after it has bent.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform float flow = 0.0;
uniform vec3 near_to = vec3(0.0, -100.0, 0.0); // The player: flowers lean away from their steps and light up.

varying vec3 at;
varying vec3 facing;
varying vec4 tone;
varying flat vec4 mine;
varying flat float touched;
varying flat float awake;

void vertex() {
	// INSTANCE_CUSTOM: s, how far across from the middle in meters, seed, size.
	mine = INSTANCE_CUSTOM;
	vec3 side = river_side(mine.x);
	vec3 foot = river_at(mine.x) + side * mine.y;
	float grown = smoothstep(0.0, 0.09, flow * 1.12 - mine.x - 0.02 * mine.z);
	// They go down into the water as the light leaves it, or they would stand in open black water.
	awake = smoothstep(0.42, 0.78, glory + 0.22 * (dice(foot.xz + 9.0) - 0.5));
	float size = mine.w * grown * awake;
	float a = mine.z * 40.0;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec3 p = VERTEX;
	p.xz = turn * p.xz;
	vec3 n = NORMAL;
	n.xz = turn * n.xz;
	vec2 away = foot.xz - near_to.xz;
	touched = smoothstep(2.0, 0.3, length(away) + abs(near_to.y) * 0.5);
	vec2 lean = vec2(sin(TIME * 0.8 + foot.x * 0.6), cos(TIME * 0.7 + foot.z * 0.5)) * 0.07 + normalize(away + 0.001) * touched * 0.35
			+ (vec2(dice(foot.xz), dice(foot.zx + 3.0)) - 0.5) * 0.5;
	at = foot + p * size;
	at.xz += lean * p.y * p.y * size;
	facing = n;
	tone = COLOR;
	VERTEX = at;
	NORMAL = n;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	vec3 n = length(facing) > 0.001 ? normalize(facing) : vec3(0.0, 1.0, 0.0);
	vec4 part = clamp(tone, 0.0, 1.0);
	n *= sign(dot(n, eye - at));
	vec3 light = normalize(vec3(0.0, 0.7, 0.0) + normalize(MIDDLE + vec3(0.0, 8.0, 0.0) - at));
	float front = dot(n, light) * 0.5 + 0.5;
	float through = smoothstep(0.1, -0.9, dot(n, light)); // The light is on the other side of the petal.
	float hue = fract(mine.z * 17.0);
	vec3 petal = hue < 0.24 ? vec3(0.92, 0.05, 0.05) : hue < 0.62 ? vec3(1.35, 1.2, 1.0) : hue < 0.8 ? vec3(1.3, 0.5, 0.42) : hue < 0.92 ? vec3(1.35, 0.78, 0.18) : vec3(0.16, 0.28, 1.0);
	// The points' colors: r how open, g how much of it is petal, b how much is its heart, a how thin.
	float vein = smoothstep(0.0, 0.35, abs(fract(UV.x * 5.0 + 0.5) - 0.5)) * 0.14 + 0.86;
	vec3 throat = mix(petal * vec3(1.0, 0.8, 0.4) + vec3(0.12, 0.1, 0.0), petal, smoothstep(0.05, 0.55, UV.y));
	vec3 color = mix(vec3(0.05, 0.15, 0.06), throat * vein, part.g);
	color = mix(color, vec3(1.8, 1.15, 0.3), part.b);
	float l = front * front * part.r;
	vec3 lit = color * mix(vec3(0.10, 0.13, 0.32), vec3(1.2, 1.1, 0.94), l);
	lit += mix(vec3(0.16, 0.3, 0.05), petal * petal + petal * 0.25, part.g) * through * mix(0.25, 0.75, part.a);
	lit *= 1.0 + touched * 1.2;
	ALBEDO = mix(LAPIS * (0.12 + 0.4 * l), lit, smoothstep(0.0, 0.8, awake));
}
