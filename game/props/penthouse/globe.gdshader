shader_type spatial;
// An old globe: sea, land and brass lines, of a world that is not quite ours.

varying vec3 place;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(cell), hash(floor(cell + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(cell + vec3(0, 1, 0) + 0.5)), hash(floor(cell + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(cell + vec3(0, 0, 1) + 0.5)), hash(floor(cell + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(cell + vec3(0, 1, 1) + 0.5)), hash(floor(cell + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec3 way = normalize(place);
	float high = noise(way * 1.9 + 4.0) * 0.6 + noise(way * 4.3 + 9.0) * 0.27 + noise(way * 11.0) * 0.13;
	float land = smoothstep(0.545, 0.555, high);
	vec3 sea = vec3(0.045, 0.1, 0.085) * (0.8 + 0.4 * noise(way * 6.0));
	vec3 ground = mix(vec3(0.42, 0.29, 0.13), vec3(0.24, 0.13, 0.06), smoothstep(0.56, 0.72, high));
	float shore = 1.0 - smoothstep(0.0, 0.018, abs(high - 0.55));
	vec2 turn = vec2(atan(way.x, way.z), asin(way.y)) / radians(15.0);
	vec2 near = abs(fract(turn + 0.5) - 0.5) / max(fwidth(turn), vec2(0.0001));
	float line = (1.0 - smoothstep(0.4, 1.2, min(near.x, near.y))) * 0.5;
	ALBEDO = mix(mix(sea, ground, land), vec3(0.5, 0.34, 0.14), max(shore * 0.6, line));
	ROUGHNESS = 0.32;
}
