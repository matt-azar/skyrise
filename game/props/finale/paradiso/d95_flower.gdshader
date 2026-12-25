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

void vertex() {
	// INSTANCE_CUSTOM: s, how far across from the middle in meters, seed, size.
	mine = INSTANCE_CUSTOM;
	vec3 side = river_side(mine.x);
	vec3 foot = river_at(mine.x) + side * mine.y;
	float grown = smoothstep(0.0, 0.09, flow * 1.12 - mine.x - 0.02 * mine.z);
	float size = mine.w * grown;
	float a = mine.z * 40.0;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec3 p = VERTEX;
	p.xz = turn * p.xz;
	vec3 n = NORMAL;
	n.xz = turn * n.xz;
	vec2 away = foot.xz - near_to.xz;
	touched = smoothstep(2.0, 0.3, length(away) + abs(near_to.y) * 0.5);
	vec2 lean = vec2(sin(TIME * 0.8 + foot.x * 0.6), cos(TIME * 0.7 + foot.z * 0.5)) * 0.07 + normalize(away + 0.001) * touched * 0.35;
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
	vec3 n = normalize(facing);
	n *= sign(dot(n, eye - at));
	float turned = dot(n, normalize(vec3(0.1, 0.9, 0.0) + normalize(MIDDLE + vec3(0.0, 6.0, 0.0) - at))) * 0.5 + 0.5;
	float kind = fract(mine.z * 17.0);
	vec3 petal = kind < 0.3 ? vec3(0.95, 0.045, 0.06) : kind < 0.62 ? vec3(1.5, 1.35, 1.15) : kind < 0.8 ? vec3(1.3, 0.42, 0.42) : kind < 0.92 ? vec3(1.4, 0.8, 0.16) : vec3(0.12, 0.26, 1.0);
	// The points' colors: r how open, g how much of it is petal, b how much is its heart.
	vec3 color = mix(vec3(0.035, 0.12, 0.07), petal, tone.g);
	color = mix(color, vec3(2.0, 1.3, 0.35), tone.b);
	color *= mix(vec3(0.12, 0.16, 0.42), vec3(1.25, 1.15, 0.98), turned * tone.r) * (1.0 + touched * 1.6);
	ALBEDO = mix(LAPIS * (0.15 + 0.5 * turned * tone.r) + petal * tone.g * 0.012, color, smoothstep(0.0, 0.3, glory));
}
