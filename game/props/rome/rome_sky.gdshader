shader_type spatial;
render_mode unshaded;
// The ceiling where Rome is out of doors.

#include "rome_weather.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = ceiling(world.xz);
}
