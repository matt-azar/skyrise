// Turns a height, in meters, into a normal without needing any UVs.
vec3 bump(vec3 normal, vec3 vertex, float height) {
	vec3 along_x = dFdx(vertex);
	vec3 along_y = dFdy(vertex);
	vec3 side_x = cross(along_y, normal);
	vec3 side_y = cross(normal, along_x);
	float area = dot(along_x, side_x);
	vec3 slope = sign(area) * (dFdx(height) * side_x + dFdy(height) * side_y);
	return normalize(max(abs(area), 1e-12) * normal - slope);
}

float grain(vec3 at) {
	at = fract(at * vec3(0.1031, 0.1030, 0.0973));
	at += dot(at, at.yxz + 33.33);
	return fract((at.x + at.y) * at.z);
}

float cloud(vec3 at) {
	vec3 cell = floor(at);
	vec3 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(
		mix(mix(grain(cell), grain(floor(cell + vec3(1, 0, 0) + 0.5)), part.x), mix(grain(floor(cell + vec3(0, 1, 0) + 0.5)), grain(floor(cell + vec3(1, 1, 0) + 0.5)), part.x), part.y),
		mix(mix(grain(floor(cell + vec3(0, 0, 1) + 0.5)), grain(floor(cell + vec3(1, 0, 1) + 0.5)), part.x), mix(grain(floor(cell + vec3(0, 1, 1) + 0.5)), grain(floor(cell + vec3(1, 1, 1) + 0.5)), part.x), part.y),
		part.z);
}
