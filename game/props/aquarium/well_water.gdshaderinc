// The Well's own water: the shared water, and the haze around the bell's lamp.

#include "water.gdshaderinc"

uniform float haze = 0.0075;

float well_grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float well_cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec2 e = vec2(0.0, 1.0);
	return mix(
		mix(mix(well_grain(i), well_grain(floor(i + e.yxx + 0.5)), f.x), mix(well_grain(floor(i + e.xyx + 0.5)), well_grain(floor(i + e.yyx + 0.5)), f.x), f.y),
		mix(mix(well_grain(floor(i + e.xxy + 0.5)), well_grain(floor(i + e.yxy + 0.5)), f.x), mix(well_grain(floor(i + e.xyy + 0.5)), well_grain(floor(i + e.yyy + 0.5)), f.x), f.y), f.z);
}

// Light that the lamp scatters toward the camera along the way to a point.
vec3 lamp_haze(vec3 world, vec3 camera) {
	if (lamp.w <= 0.0) {
		return vec3(0.0);
	}
	vec3 way = world - camera;
	float far = max(length(way), 0.001);
	way /= far;
	vec3 to_lamp = lamp.xyz - camera;
	float along = dot(to_lamp, way);
	float aside = sqrt(max(dot(to_lamp, to_lamp) - along * along, 0.0)) + 0.22;
	float sum = (atan((far - along) / aside) + atan(along / aside)) / aside;
	return lamp_color * vec3(0.25, 0.8, 0.95) * sum * haze * exp(-murk * 0.5 * max(along, 0.0));
}

vec3 well_water(vec3 color, vec3 normal, vec3 world, vec3 camera, vec3 shine) {
	return underwater(color, normal, world, camera, shine) + lamp_haze(world, camera);
}

// A bright spot of the lamp on something polished.
float lamp_gloss(vec3 normal, vec3 world, vec3 camera, float power) {
	if (lamp.w <= 0.0) {
		return 0.0;
	}
	vec3 to_lamp = lamp.xyz - world;
	vec3 half_way = normalize(normalize(to_lamp) + normalize(camera - world));
	return pow(max(dot(normal, half_way), 0.0), power) * max(1.0 - length(to_lamp) / lamp.w, 0.0);
}
