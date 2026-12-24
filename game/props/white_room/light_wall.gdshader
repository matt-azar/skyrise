shader_type spatial;
// The passage's walls. The light comes toward whoever walks in from the elevator.

#include "res://game/props/white_room/light_streaks.gdshaderinc"

uniform float speed = 1.0;

varying vec3 place;
varying float level; // 1 on a floor or ceiling.

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	level = abs(NORMAL.y);
}

void fragment() {
	float side = place.x < 0.0 ? 0.0 : 31.0;
	float height = place.y - NODE_POSITION_WORLD.y;
	float across = level > 0.5 ? abs(place.x) + 50.0 : height + side;
	vec3 light = streaks(across, -place.z, TIME * speed);
	float far = smoothstep(2.0, 15.0, place.z);
	ALBEDO = vec3(0.012);
	EMISSION = light * mix(0.8, 2.6, far);
	ROUGHNESS = 0.25;
	SPECULAR = 0.4;
}
