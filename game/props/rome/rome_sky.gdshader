shader_type spatial;
render_mode unshaded;
// The ceiling where Rome is out of doors.

#include "rome_weather.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 edge = vec2(19.8, 14.8) - abs(world.xz); // The building's outside walls.
	ALBEDO = mix(HAZE * (1.0 + flash), sky(world.xz), smoothstep(0.0, 3.2, min(edge.x, edge.y)));
}
