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
	// Straight up you see out. Farther off, the surface is a mirror of the deep.
	float open = smoothstep(0.35, 0.85, abs(way.y));
	float ripple = caustic(world.xz * 0.7);
	vec3 sky = vec3(0.55 + 0.9 * ripple);
	vec3 mirror = water_color * (0.6 + 0.8 * ripple);
	ALBEDO = underwater(vec3(0.0), vec3(0.0, -1.0, 0.0), world, CAMERA_POSITION_WORLD,
			mix(mirror, sky, open) * light_color * light_power);
}
