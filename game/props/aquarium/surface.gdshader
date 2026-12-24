shader_type spatial;
// The top of the water from below: a bright rippling sheet with lamps over it.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	ALBEDO = underwater(vec3(0.0), vec3(0.0, -1.0, 0.0), world, CAMERA_POSITION_WORLD, surface_from_below(way, world.xz));
}
