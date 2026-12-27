// The light of Saturn: warm where the sun of the place falls, lapis where it does not.
// The sun is a real lamp with shadows (D93Hall). Light from all around comes from the level's look.
#include "../../../finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

const vec3 D93_LAPIS = vec3(0.0110, 0.0230, 0.1150);
const vec3 D93_GOLD = vec3(0.92, 0.60, 0.19);

float d93_grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float d93_cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(d93_grain(i), d93_grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(d93_grain(floor(i + vec3(0, 1, 0) + 0.5)), d93_grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(d93_grain(floor(i + vec3(0, 0, 1) + 0.5)), d93_grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(d93_grain(floor(i + vec3(0, 1, 1) + 0.5)), d93_grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

// What polished gold sees: the bright sky, a band of deeper gold at the horizon, lapis below.
vec3 d93_mirror(vec3 way, float soft) {
	float up = way.y;
	vec3 sky = mix(vec3(1.05, 0.76, 0.40), vec3(1.75, 1.52, 1.08), smoothstep(-0.05 - soft, 0.60 + soft, up));
	sky += vec3(1.8, 1.6, 1.25) * smoothstep(0.80 - soft, 1.0, up);
	return mix(D93_LAPIS * 2.4, sky, smoothstep(-0.30 - soft, 0.12 + soft, up));
}

// Light from all around. What is shut in turns to lapis, not to black.
vec3 d93_around(vec3 normal, float open) {
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, normal.y * 0.5 + 0.5);
	return mix(D93_LAPIS * 0.55, light, smoothstep(0.05, 1.0, open) * open);
}

// Gold leaf laid by hand: squares that lap, each with its own tilt, rubbed through to the red clay.
// `flat_` is a place on the surface in meters. Gives the color, and in `tilt` how the leaf leans.
vec3 d93_leaf(vec2 flat_, float meters, float worn, float rub, out vec2 tilt) {
	vec2 p = flat_ / meters;
	p.x += floor(p.y) * 0.37;
	vec2 cell = floor(p);
	vec2 on = fract(p);
	float near = clamp(1.5 - fwidth(p.x) * 2.5 - fwidth(p.y) * 2.5, 0.0, 1.0);
	vec3 own = vec3(d93_grain(vec3(cell, 1.0)), d93_grain(vec3(cell, 7.0)), d93_grain(vec3(cell, 13.0)));
	tilt = (own.xy - 0.5) * near;
	float lap = smoothstep(0.035, 0.0, min(on.x, on.y)) * near * 0.6;
	float bare = smoothstep(0.55, 0.85, rub + lap * 0.25 + (own.z - 0.5) * 0.3) * worn;
	vec3 gold = D93_GOLD * mix(1.0, mix(0.90, 1.07, own.z), near) * (1.0 + lap * 0.18);
	return mix(gold, vec3(0.42, 0.13, 0.055), bare);
}

// A pale stone, from one with dark veins.
vec3 d93_ivory(vec3 stone) {
	return mix(vec3(0.93, 0.90, 0.84), stone, 0.38) * 1.02;
}

// A frieze that climbs an upright, on all four faces: how it leans along and across, how open it is and where it is raised.
vec4 d93_climbing(sampler2DArray strips, float which, vec3 own, vec3 facing, float high) {
	bool aside = abs(facing.x) > abs(facing.z);
	float across = (aside ? own.z / 0.20 : own.x / 0.25) + 0.5;
	vec4 cut = texture(strips, vec3(own.y / high * (aside ? 3.0 : 2.0) + (aside ? 0.4 : 0.0), across, which));
	return vec4((cut.rg - 0.5) / 0.30, cut.b * 1.15, cut.a);
}

vec3 d93_leaning(vec3 facing, vec2 slope) {
	return vec3(0.0, slope.x, 0.0) + (abs(facing.x) > abs(facing.z) ? vec3(0.0, 0.0, slope.y) : vec3(slope.y, 0.0, 0.0));
}

// Turns a way round the vertical, to where X points.
vec3 d93_turned(vec3 way, vec3 x) {
	return vec3(way.x * x.x - way.z * x.z, way.y, way.x * x.z + way.z * x.x);
}
