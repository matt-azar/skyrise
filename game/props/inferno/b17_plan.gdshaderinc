// The plan of B17, the gilded offices: where the gilding has come off its ceiling, how the coves light it and how the
// desk lamps do. tools/inferno/b17_art.py paints the two pictures, and tools/inferno/b17_plan.py has the measures.
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D peel_map : filter_linear, repeat_disable;
uniform sampler2D way_map : filter_linear, repeat_disable;

const float BASE = -79.0; // The level's floor in the world.
const float SOFFIT = 4.27;
const vec3 COVE = vec3(1.0, 0.95, 0.82);
const vec3 COLD = vec3(0.95, 0.98, 1.0);
const vec3 GOLD = vec3(0.80, 0.605, 0.25); // Where it catches the light,
const vec3 DEEP = vec3(0.115, 0.080, 0.026); // and where it doesn't.
const vec3 LEAD = vec3(0.200, 0.206, 0.214);
const float LEAF = 0.085; // Gold leaf comes in squares.

vec2 plan_uv(vec2 p) {
	return (p - vec2(-19.0, -6.0)) / 38.0;
}

float grain2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(finale_grain, (i + f + 0.5) / GRAIN_DOTS, 0.0).r;
}

// Without baked light, lamps of the levels above and below would shine through the floors. `to` points at the light, in the world.
// What is near is ours: theirs are never closer than some meters.
float own_lamp(float up, vec3 to, float near_) {
	float high = (5.3 - up) / 8.5;
	float low = -(up + 2.9) / 9.0;
	return max(smoothstep(high + 0.08, high - 0.04, to.y) * smoothstep(low - 0.08, low + 0.04, to.y), smoothstep(0.22, 0.34, near_) * step(up, 3.5));
}
