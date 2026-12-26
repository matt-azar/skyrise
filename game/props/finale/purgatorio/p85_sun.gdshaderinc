// The low sun of 85. tools/finale/p85_sun.py drew how near to it the first thing is along each ray.
// P85.material() sets all of this. Nothing here needs a live lamp.
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D sun_map : filter_nearest, repeat_disable;
uniform sampler2D sun_grown : filter_nearest, repeat_disable; // The same for the tree that the player plants.
uniform vec4 sun_box; // The least u and v, and one divided by the width and height, in meters.
uniform vec4 sun_grown_box;
uniform vec3 sun_origin; // The floor's place in the world.
uniform vec3 sun_way = vec3(-0.734, 0.299, 0.609);
uniform vec3 sun_u;
uniform vec3 sun_v;
uniform float grown = 0.0; // How much of its shadow the new tree throws.
uniform float breeze = 1.0;

float sun_dots(sampler2D from, vec2 uv, float far, out float before) {
	vec4 near = textureGather(from, uv);
	vec2 f = fract(uv * vec2(textureSize(from, 0)) - 0.5);
	vec4 lit = step(near, vec4(far));
	before = max(max(near.x, near.y), max(near.z, near.w)) - far;
	return mix(mix(lit.w, lit.z, f.x), mix(lit.x, lit.y, f.x), f.y);
}

float sun_seen(sampler2D from, vec4 box, vec3 p, float bias, int fineness) {
	vec2 uv = (vec2(dot(p, sun_u), dot(p, sun_v)) - box.xy) * box.zw;
	if (uv.x <= 0.0 || uv.y <= 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		return 1.0;
	}
	float far = dot(p, sun_way) + bias;
	float before;
	float reached = sun_dots(from, uv, far, before);
	if (fineness < 1) {
		return reached;
	}
	// The spots of light under a tree move with its leaves, and are softer the farther they fell.
	float height = clamp(before, 0.0, 14.0);
	uv += box.zw * breeze * height * 0.006 * vec2(sin(TIME * 0.9 + p.x * 0.7 + p.z), sin(TIME * 0.7 + p.z * 0.9));
	float wide = 0.024 + height * 0.004;
	float a;
	vec2 r = box.zw * wide;
	if (finale_detail < 0.25) { // Low asks three times, along the slant of most edges.
		return (reached + sun_dots(from, uv + r * vec2(0.8, 0.7), far, a) + sun_dots(from, uv - r * vec2(0.8, 0.7), far, a)) / 3.0;
	}
	reached += sun_dots(from, uv + r * vec2(1.0, 0.35), far, a);
	reached += sun_dots(from, uv + r * vec2(-0.35, 1.0), far, a);
	reached += sun_dots(from, uv + r * vec2(-1.0, -0.35), far, a);
	reached += sun_dots(from, uv + r * vec2(0.35, -1.0), far, a);
	return reached * 0.2;
}

// How much of the sun reaches a place. `fineness` 0 asks once, for leaves, and 1 five times.
float sunlight(vec3 at, float bias, int fineness) {
	vec3 p = at - sun_origin;
	float reached = sun_seen(sun_map, sun_box, p, bias, fineness);
	if (grown > 0.0) {
		reached *= mix(1.0, sun_seen(sun_grown, sun_grown_box, p, bias, fineness), grown);
	}
	return reached;
}

// The same for a surface. One that the light only grazes would shade itself in streaks, so it is asked farther off.
float sunlight_on(vec3 at, vec3 n, float onto) {
	if (onto <= 0.02) {
		return 0.0;
	}
	float graze = 1.0 - clamp(onto, 0.0, 1.0);
	return sunlight(at + n * (0.03 + 0.10 * graze * graze), 0.05 + 0.16 * graze, 1) * smoothstep(0.02, 0.24, onto);
}
