// Lets a room look out on a place far bigger than the building.
//
// Things outside the room's box are real models at their real distances. Their
// depth is squeezed into a thin shell just inside the walls, in the right order,
// so they hide the walls and each other and still move past each other as they
// should. Anything inside the box is drawn as usual.

uniform vec3 room_min;
uniform vec3 room_max;
// Gaps: the first on the +x side as z from, z to, y from, y to, the second on the
// +z side as x from, x to, y from, y to. World coordinates.
uniform vec4 east_gap = vec4(0.0);
uniform vec4 south_gap = vec4(0.0);
// Draw only what is seen through the east gap, such as a window. Otherwise
// the gaps are left open, such as for a door.
uniform bool only_gap = false;

const float SHELL = 0.04;

bool in_gap(vec2 at, vec4 gap) {
	return at.x > gap.x && at.x < gap.y && at.y > gap.z && at.y < gap.w;
}

// False if this pixel must not be drawn. Otherwise sets the depth to write.
bool elsewhere(vec3 world, vec3 eye, mat4 view, mat4 projection, inout float depth) {
	vec3 way = world - eye;
	way += vec3(lessThan(abs(way), vec3(1e-6))) * 1e-6;
	vec3 a = (room_min - eye) / way;
	vec3 b = (room_max - eye) / way;
	vec3 enter = min(a, b);
	vec3 leave = max(a, b);
	float into = max(max(enter.x, enter.y), enter.z);
	float out_of = min(min(leave.x, leave.y), leave.z);
	if (into >= out_of || out_of < 0.0 || into > 1.0) {
		return false;
	}
	if (out_of >= 1.0) {
		return !only_gap;
	}
	vec3 at = eye + way * out_of;
	bool east = way.x > 0.0 && leave.x <= out_of && in_gap(at.zy, east_gap);
	bool south = way.z > 0.0 && leave.z <= out_of && in_gap(at.xy, south_gap);
	if (only_gap != (east || south)) {
		return false;
	}
	vec3 near = eye + way * (out_of - SHELL * out_of / length(way));
	vec4 clip = projection * (view * vec4(near, 1.0));
	depth = clip.z / clip.w;
	return true;
}
