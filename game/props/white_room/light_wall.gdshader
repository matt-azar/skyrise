shader_type spatial;
// The passage's walls. The light comes toward whoever walks in from the elevator.

#include "res://game/props/white_room/light_streaks.gdshaderinc"

uniform float speed = 1.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float side = place.x < 0.0 ? 0.0 : 31.0;
	float height = place.y - NODE_POSITION_WORLD.y;
	vec3 light = streaks(height + side, -place.z, TIME * speed);
	float far = smoothstep(2.0, 15.0, place.z);
	ALBEDO = vec3(0.012);
	EMISSION = light * mix(1.3, 3.2, far);
	ROUGHNESS = 0.25;
	SPECULAR = 0.4;
}
