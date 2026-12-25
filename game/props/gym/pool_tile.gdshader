shader_type spatial;
// Glazed tile of the basin, with the lane lines, the net of light and the light of
// the lamps under water. Its place in the world decides what it shows.

#include "pool_water.gdshaderinc"

uniform bool plain = false; // Steps and trim: no lines.

varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	vec3 normal = normalize(way);
	float width = length(fwidth(at)) * 0.7;
	vec3 color = tile_color(at, plain ? vec3(1.0, 0.0, 0.0) : normal, width);
	if (plain) {
		color = mix(vec3(0.80, 0.86, 0.86), color, 0.12);
	}
	ALBEDO = color;
	ROUGHNESS = 0.22;
	SPECULAR = 0.4;
	if (at.y < TOP) {
		vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
		vec3 kept = eye.y < TOP ? exp(-LOSS * water_between(eye, at) * tint()) : vec3(1.0);
		ALBEDO = color * 0.35 * kept;
		SPECULAR = 0.05;
		ROUGHNESS = 0.6;
		EMISSION = color * light_under(at, normal, log2(max(width * 140.0, 1.0))) * kept;
	}
}
