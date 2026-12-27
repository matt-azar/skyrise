// What everything on B14 shares: the reek that lies over the marsh, the red that comes through it from the city,
// and the fires that are lit there. The water is at the floor's 0, and what stands in it is drawn a second time
// upside down below it, as its likeness. Those copies are turned over by a size of -1, and are lit as the thing itself.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float base = 0.0; // The water, in the world.
uniform vec4 flames[4]; // The baskets on the tower, the one that answers, the lamp of the boat and the one at the foot of the stair: where, and how strong.
uniform float parted = 0.0; // How far the mist has opened for somebody who stands still.
uniform float kindled = 0.0; // How much brighter the city burns, once the player has crossed.

const vec3 REEK = vec3(0.0088, 0.0165, 0.0108);
const vec3 FURNACE = vec3(0.215, 0.0125, 0.0030);
const vec3 FLAME = vec3(1.0, 0.115, 0.018);

float b14_grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float b14_cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(b14_grain(i), b14_grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(b14_grain(floor(i + vec2(0, 1) + 0.5)), b14_grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float b14_grain3(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float b14_cloud3(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(b14_grain3(i), b14_grain3(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(b14_grain3(floor(i + vec3(0, 1, 0) + 0.5)), b14_grain3(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(b14_grain3(floor(i + vec3(0, 0, 1) + 0.5)), b14_grain3(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(b14_grain3(floor(i + vec3(0, 1, 1) + 0.5)), b14_grain3(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

// The color of the air in a direction: green and black, and red over the city, which is north.
vec3 b14_air(vec3 way) {
	float up = abs(way.y);
	float toward = max(-normalize(vec3(way.x, 0.0001, way.z)).z, 0.0);
	float red = pow(abs(toward), 9.0) * exp(-up * 6.0) + 0.07 * pow(abs(toward), 2.0) * exp(-up * 2.6);
	return REEK * (0.55 + 1.5 * exp(-up * 6.0)) + FURNACE * red * (0.55 + 0.35 * kindled);
}

// Lays the air between the camera and a place over its color.
vec3 b14_veil(vec3 color, vec3 camera, vec3 at) {
	vec3 way = at - camera;
	float far = length(way);
	float low = exp(-abs(at.y - base) * 0.16);
	float thick = 1.0 - exp(-far * mix(0.0065, 0.0175, low) * mix(1.0, 0.72, parted));
	return mix(color, b14_air(way / max(far, 0.001)) * 1.15, thick);
}

// The light of the fires on a place. `reaches` is how much of the baskets' light gets there.
vec3 b14_flames(vec3 at, vec3 normal, float reaches, float wrap) {
	vec3 light = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		if (flames[i].w < 0.001) {
			continue;
		}
		vec3 way = flames[i].xyz - at;
		float far = length(way);
		float lit = clamp((dot(normal, way / max(far, 0.01)) + wrap) / (1.0 + wrap), 0.0, 1.0);
		float size = i == 0 ? 60.0 : i == 3 ? 95.0 : 7.0;
		light += FLAME * (i >= 2 ? vec3(1.0, 2.2, 2.6) : vec3(1.0, 1.35, 1.2)) * flames[i].w * lit * size / (far * far + (i == 0 ? 9.0 : i == 3 ? 4.0 : 1.2)) * (i == 0 ? reaches : 1.0);
	}
	return light;
}
