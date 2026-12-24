shader_type spatial;
render_mode unshaded;
// The passage's far wall, drawn as if the passage went on without end.

#include "res://game/props/white_room/light_streaks.gdshaderinc"

const float HALF = 1.62; // Half the passage's width, in meters.
const float MIDDLE = 1.65;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Carry the line of sight on to the walls that would be there.
	vec3 way = normalize(place - CAMERA_POSITION_WORLD);
	float height = place.y - NODE_POSITION_WORLD.y;
	float side = way.x < 0.0 ? -HALF : HALF;
	float to_side = (side - place.x) / (abs(way.x) < 0.0005 ? 0.0005 * sign(side) : way.x);
	float floor_height = way.y < 0.0 ? 0.0 : 3.7;
	float to_flat = (floor_height - height) / (abs(way.y) < 0.0005 ? 0.0005 : way.y);
	to_flat = to_flat < 0.0 ? 1000.0 : to_flat;
	float reach = min(to_side, to_flat);
	vec3 hit = vec3(place.x, height, place.z) + way * reach;
	float offset = side < 0.0 ? 0.0 : 31.0;
	vec3 light = streaks(hit.y + offset, -hit.z, TIME) * 3.2;
	if (to_flat < to_side) {
		light *= way.y < 0.0 ? 0.12 : 0.05;
	}
	light = min(light, vec3(1.6));
	// Far off the streaks are finer than a pixel, so they melt into one glow.
	float far = smoothstep(1.0, 16.0, reach);
	vec3 glow = 0.35 + 0.25 * cos(6.28318 * (reach * 0.03 - TIME * 0.05 + vec3(0.1, 0.38, 0.62)));
	light = mix(light, glow, far);
	ALBEDO = mix(light, vec3(0.85, 0.93, 1.0), smoothstep(12.0, 70.0, reach));
}
