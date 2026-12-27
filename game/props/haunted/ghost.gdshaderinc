// How a ghost moves, shared by its three passes so that they line up.
// Vertex colors are described in tools/assets/haunted_ghosts.py.

uniform float presence = 1.0;
uniform float neck = 1.49;
uniform float waist = 1.06;
/// 1 for grown figures. A child's hem is nearer the ground.
uniform float stature = 1.0;
uniform float bow = 0.0;
/// How the head is turned: around, and down.
uniform vec2 look = vec2(0.0);
/// Where the cloth trails to, in the figure's own space.
uniform vec3 trail = vec3(0.0);

varying vec3 rest; // Where a point is before it moves.

mat3 around_y(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

mat3 around_x(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

void pose_ghost(inout vec3 p, inout vec3 n, vec4 kind) {
	vec3 at = p;
	mat3 head = around_y(look.x * kind.a) * around_x(look.y * kind.a);
	vec3 pivot = vec3(0.0, neck, -0.015);
	p = pivot + head * (p - pivot);
	n = head * n;
	mat3 bent = around_x(bow * 0.75 * smoothstep(waist - 0.05, waist + 0.3, at.y));
	pivot = vec3(0.0, waist, 0.0);
	p = pivot + bent * (p - pivot);
	n = bent * n;
	float low = clamp(1.0 - at.y / (1.25 * stature), 0.0, 1.0);
	float loose = low * low * 0.05 + kind.b * 0.016;
	float t = TIME * 0.8;
	p.x += loose * (sin(t + at.y * 4.0) + 0.5 * sin(t * 1.7 + at.y * 7.0 + at.z * 3.0));
	p.z += loose * (cos(t * 0.8 + at.y * 3.3) + 0.5 * sin(t * 1.3 + at.x * 5.0));
	p += trail * low * low;
	p.y += 0.012 * sin(t * 0.7);
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float mist(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash3(floor(i + vec3(0, 1, 0) + 0.5)), hash3(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash3(floor(i + vec3(0, 0, 1) + 0.5)), hash3(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash3(floor(i + vec3(0, 1, 1) + 0.5)), hash3(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

/// Wisps from 0 to 1 which rise through the figure.
float wisps(vec3 from, float own) {
	vec3 at = from / stature * vec3(5.0, 2.6, 5.0) + vec3(own, -TIME * 0.32, 0.0);
	return 0.65 * mist(at) + 0.35 * mist(at * 2.7 + 5.0);
}

/// 1 where there is a figure, falling to 0 in tatters above the ground.
float hem(vec3 from, float cloud) {
	return smoothstep(0.12, 0.8, from.y / stature + (cloud - 0.5) * 0.7);
}
