// The room on level 53 ends at 5.6 m, and the sea does not. What reaches higher than that is drawn at
// its true place on the screen, and only its depth is that of the ceiling where the line of sight
// goes through. So nothing is really above the ceiling, and it still looks as far away as it is.
// Include after deep_water.gdshaderinc.

const float ROOF = 5.57; // Just under the ceiling's sheet
const vec4 STAIRWELL = vec4(8.15, -4.9, 10.05, 1.3); // The hole in the ceiling: a true way up

// From above the ceiling nothing is higher than it.
vec3 below_deck(vec3 world, vec3 eye) {
	if (eye.y > bed + ROOF) {
		world.y = min(world.y, bed + ROOF - 0.02);
	}
	return world;
}

vec4 through(vec3 world, vec3 eye, mat4 view, mat4 projection) {
	vec4 at = projection * (view * vec4(world, 1.0));
	float room = bed + ROOF - eye.y;
	if (room > 0.0) { // `up` is 1 at the ceiling. The little share of it keeps near things before far ones.
		float up = (world.y - eye.y) / room;
		at.z = -projection[2][2] * at.w + projection[3][2] * max(1.0, up + 0.02);
	}
	return at;
}

// Whether something overhead is seen through the stairs' hole, which has a real shaft in it.
bool in_stairwell(vec3 world, vec3 eye) {
	float room = bed + ROOF - eye.y;
	if (room <= 0.0 || world.y < bed + ROOF) {
		return false;
	}
	vec2 at = mix(eye.xz, world.xz, room / (world.y - eye.y));
	return at.x > STAIRWELL.x && at.x < STAIRWELL.z && at.y > STAIRWELL.y && at.y < STAIRWELL.w;
}
