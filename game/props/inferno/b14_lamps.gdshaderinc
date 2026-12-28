// The row of red lamps on the far walls of B14, as wet things mirror it. Everything here is worked out from the plan in
// tools/inferno_models/b14_bath.py (LAMPS_EAST, LAMPS_SOUTH): the walls at x = ±17.7 and z = 28.7, the lamps 2 m up.
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float base = -64.0; // The level's floor in the world. B14Water sets it.

const vec3 LAMP = vec3(1.0, 0.045, 0.012);
const float LAMP_X = 17.7;
const float LAMP_Z = 28.7;
const float LAMP_UP = 2.02;
const float STEP_X = 2.46667;
const float STEP_Z = 3.7;

float grain2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(finale_grain, (i + f + 0.5) / GRAIN_DOTS, 0.0).r;
}

// How far a place along the arcade is from the nearest column, so that columns stand dark before the lamps.
float between_columns(float z) {
	float m = (z >= 7.6 && z <= 22.4) ? abs(fract((z - 7.6) / 4.9333 + 0.5) - 0.5) * 4.9333 : min(min(abs(z - 4.0), abs(z - 26.0)), min(abs(z + 0.375), abs(z - 7.6)));
	return smoothstep(0.16, 0.34, m);
}

// One row, on a wall that is `off` away in the direction `way` moves by `toward` each meter. `side` is how far along the
// ray gets, `first` a lamp and `each` the way to the next one. `wide` draws a light out sideways, `tall` upward.
float lamp_row(float t, float along, float up, float first, float each, float wide, float tall) {
	float d = abs(fract((along - first) / each + 0.5) - 0.5) * each;
	float h = up - LAMP_UP;
	float spread = wide * (0.6 + 0.05 * t);
	return (exp(-d * d / (spread * spread)) + 0.10 * exp(-d * 1.8)) * exp(-h * h / (tall * tall));
}

// The red light that comes back along `way` from a wet place `at` (in the level's own meters).
vec3 lamps_mirrored(vec3 at, vec3 way, float wide, float tall) {
	float sum = 0.0;
	if (abs(way.x) > 0.02) {
		float t = (LAMP_X * sign(way.x) - at.x) / way.x;
		vec3 hit = at + way * t;
		float seen = smoothstep(29.3, 28.3, hit.z) * smoothstep(-5.0, -4.2, hit.z);
		if (abs(at.x) < 11.0) { // From the galleries, between the columns.
			float s = (11.0 * sign(way.x) - at.x) / way.x;
			seen *= between_columns(at.z + way.z * s) * step(at.z + way.z * s, 28.7) * step(at.y + way.y * s, 3.2);
		} else if (at.x * way.x < 0.0) { // Across the whole hall there is too much in between.
			seen *= 0.0;
		}
		sum += lamp_row(t, hit.z, hit.y, 7.6 - 0.5 * STEP_X, STEP_X, wide, tall) * seen * exp(-t * 0.02);
	}
	if (way.z > 0.02) {
		float t = (LAMP_Z - at.z) / way.z;
		vec3 hit = at + way * t;
		float seen = smoothstep(11.0, 10.3, abs(hit.x));
		if (at.z < 26.0) {
			float s = (26.0 - at.z) / way.z;
			float x = at.x + way.x * s;
			seen *= smoothstep(0.16, 0.34, abs(fract(x / STEP_Z + 0.5) - 0.5) * STEP_Z) * step(at.y + way.y * s, 3.2);
		}
		sum += lamp_row(t, hit.x, hit.y, 1.85, STEP_Z, wide, tall) * seen * exp(-t * 0.02);
	}
	return LAMP * sum;
}
