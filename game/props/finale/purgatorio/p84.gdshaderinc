// What the shaders of 84 share: noise, and the warm light that the windows in the dust throw on what is near.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float embers = 1.0; // How brightly the windows burn. P84Scenery sets it for all of them.
uniform float base = 0.0; // How high the level's 0 is in the world.
uniform float gloria = 0.0; // Rises when a soul is freed.

const vec4 P84_TOWER = vec4(-12.0, 12.6, 2.7, 0.0); // From, to, and half as wide.

float p84_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float p84_cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(p84_hash(i), p84_hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(p84_hash(floor(i + vec2(0, 1) + 0.5)), p84_hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float p84_clouds(vec2 p) {
	if (finale_detail < 0.25) { // On Low the finest of the three is left at its middle.
		return p84_cloud(p) * 0.55 + p84_cloud(p * 2.13 + 7.1) * 0.3 + 0.075;
	}
	return p84_cloud(p) * 0.55 + p84_cloud(p * 2.13 + 7.1) * 0.3 + p84_cloud(p * 4.7 + 3.3) * 0.15;
}

vec3 p84_warm(vec3 at, vec3 normal) {
	vec3 nearest = vec3(clamp(at.x, P84_TOWER.x, P84_TOWER.y), base, clamp(at.z, -P84_TOWER.z, P84_TOWER.z));
	vec3 way = nearest - at;
	float far = length(way);
	float falls = 1.0 / (1.0 + far * far * 0.75);
	float lit = clamp(dot(normal, way / max(far, 0.01)) * 0.7 + 0.3, 0.0, 1.0);
	return vec3(1.0, 0.5, 0.17) * falls * lit * embers * 1.5;
}

// The last light climbs the mountain: down on the shelf there is little left of it.
float p84_last(float up) {
	return mix(0.03, 1.3, smoothstep(6.0, 21.0, up));
}
