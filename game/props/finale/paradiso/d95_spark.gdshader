shader_type spatial;
// Living sparks that leap out of the river, sink into the flowers and plunge back.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
#include "d95.gdshaderinc"

uniform float flow = 0.0;
uniform float lively = 1.0;
uniform vec3 gather = vec3(0.0, -100.0, 0.0); // Somebody who stands still. Some come to them.
uniform float gathered = 0.0;

varying vec3 at;
varying flat float shown;
varying flat float seed;

void vertex() {
	// INSTANCE_CUSTOM: s, side, seed, seed.
	vec4 mine = INSTANCE_CUSTOM;
	seed = mine.z;
	float t = fract(TIME * (0.16 + 0.12 * mine.w) + mine.z * 9.0);
	float leap = fract(t * 2.0);
	float across = t < 0.5 ? mix(mine.y * 1.5, sign(mine.y) * 4.6, leap) : mix(sign(mine.y) * 4.6, mine.y * 1.5, leap);
	vec3 here = river_at(mine.x) + river_side(mine.x) * across;
	here.y += 0.5 + 4.0 * leap * (1.0 - leap) * (0.8 + 2.4 * mine.w);
	float comes = step(0.6, fract(mine.z * 31.0)) * gathered * smoothstep(26.0, 14.0, distance(here, gather));
	float a = TIME * (0.7 + mine.w) + mine.z * 60.0;
	here = mix(here, gather + vec3(cos(a) * (0.7 + mine.w), 0.4 + 1.5 * fract(mine.z * 77.0) + 0.2 * sin(a * 1.7), sin(a) * (0.7 + mine.w)), comes);
	shown = smoothstep(0.0, 0.04, flow * 1.06 - mine.x) * lively * (0.55 + 0.45 * sin(TIME * 5.0 + mine.z * 90.0));
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	shown *= mix(smoothstep(1.0, 5.0, distance(eye, here)), 1.0, comes); // Not in the eye.
	vec3 to_eye = normalize(eye - here);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye) + vec3(1e-12));
	float size = (0.11 + 0.1 * mine.w) * mix(1.0, 0.45, comes) * (1.0 + distance(eye, here) * 0.012);
	at = here + (side * VERTEX.x + cross(to_eye, side) * VERTEX.y) * size * 2.0;
	VERTEX = at;
}

void fragment() {
	if (is_through(at, CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0))) {
		discard;
	}
	float r = length(UV * 2.0 - 1.0);
	float light = 0.06 / (r * r + 0.03) * smoothstep(1.0, 0.3, r);
	ALBEDO = mix(vec3(1.0, 0.62, 0.2), vec3(1.0, 0.3, 0.14), step(0.7, fract(seed * 5.0))) * light * shown * 1.7;
}
