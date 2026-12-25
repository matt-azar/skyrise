// What the plants and the ground of the garden share: the light that falls through the trees, from
// a picture of the garden seen from above (tools/finale/p86_garden.py), and the wind, which
// always blows west.
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D ground_map : repeat_disable, filter_linear_mipmap; // Red is sun, green is trodden, blue is open sky.
uniform float top = 12.0; // Height of the garden in the world.
uniform vec4 bloom = vec4(0.0, 0.0, -10.0, 0.0); // Where a wave of opening flowers began, how far it is, and how strong.

vec4 ground_at(vec2 at) {
	return textureLod(ground_map, (at - vec2(32.0, -52.0)) / 104.0, 0.0);
}

// How much of the low sun reaches a place over the ground. `ahead` steps out of its own shadow.
float sun_at(vec3 at, float ahead) {
	vec3 sun = finale_key_b.xyz;
	float high = max(at.y - top, 0.0);
	vec2 falls = sun.xz / max(sun.y, 0.1);
	return textureLod(ground_map, (at.xz - falls * (high - ahead) - vec2(32.0, -52.0)) / 104.0, 0.0).r;
}

vec3 windy(vec3 at, float much, float now) {
	float gust = sin(at.x * 0.13 + at.z * 0.05 + now * 0.7) * 0.5 + 0.5;
	float flutter = sin(now * 2.1 + at.x * 0.9 + at.z * 1.3) * 0.35 + sin(now * 3.7 + at.x * 2.3 - at.z * 1.7) * 0.18;
	return vec3(-(0.35 + 0.65 * gust + 0.4 * flutter), -0.12 * gust, 0.25 * flutter) * much;
}
