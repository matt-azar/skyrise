shader_type spatial;
// The suite's floor: square panels lit from below. When `stars` rises the panels
// clear, and there is nothing under the room but the night and one planet.

uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform float glow = 1.0;
uniform float warmth : hint_range(0.0, 1.0) = 0.0; // The light ages with the room.

const float PANEL = 1.2;
const vec3 PLANET = vec3(9.5, -30.0, 9.0); // From the floor, in meters.
const float PLANET_SIZE = 19.0;

varying vec3 place;

float hash(vec3 at) {
	at = fract(at * vec3(0.1031, 0.1030, 0.0973));
	at += dot(at, at.yxz + 33.33);
	return fract((at.x + at.y) * at.z);
}

float value_noise(vec3 at) {
	vec3 cell = floor(at);
	vec3 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(
		mix(mix(hash(cell), hash(floor(cell + vec3(1, 0, 0) + 0.5)), part.x), mix(hash(floor(cell + vec3(0, 1, 0) + 0.5)), hash(floor(cell + vec3(1, 1, 0) + 0.5)), part.x), part.y),
		mix(mix(hash(floor(cell + vec3(0, 0, 1) + 0.5)), hash(floor(cell + vec3(1, 0, 1) + 0.5)), part.x), mix(hash(floor(cell + vec3(0, 1, 1) + 0.5)), hash(floor(cell + vec3(1, 1, 1) + 0.5)), part.x), part.y),
		part.z);
}

float cloudy(vec3 at) {
	float sum = 0.0;
	float share = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += value_noise(at) * share;
		at = at * 2.03 + 7.1;
		share *= 0.5;
	}
	return sum;
}

vec3 night(vec3 way) {
	vec3 sum = vec3(0.004, 0.006, 0.014);
	for (int i = 0; i < 2; i++) {
		float fine = i == 0 ? 70.0 : 150.0;
		vec3 cell = floor(way * fine);
		float luck = hash(cell + float(i) * 91.0);
		float bright = smoothstep(0.985, 1.0, luck);
		float spot = 1.0 - smoothstep(0.0, 0.42, length(fract(way * fine) - 0.5));
		sum += mix(vec3(0.7, 0.82, 1.0), vec3(1.0, 0.88, 0.7), hash(cell + 5.0)) * bright * spot * (i == 0 ? 2.2 : 0.9);
	}
	return sum;
}

vec3 below(vec3 from, vec3 way) {
	vec3 to_middle = from - PLANET;
	float b = dot(to_middle, way);
	float c = dot(to_middle, to_middle) - PLANET_SIZE * PLANET_SIZE;
	float inside = b * b - c;
	// How near the line of sight passes, for the air around the planet.
	float miss = sqrt(max(dot(to_middle, to_middle) - b * b, 0.0));
	vec3 air = vec3(0.16, 0.42, 1.0) * exp(-max(miss - PLANET_SIZE, 0.0) * 1.6) * 0.5;
	if (inside < 0.0) {
		return night(way) + air;
	}
	vec3 normal = (to_middle + way * (-b - sqrt(inside))) / PLANET_SIZE;
	float turn = TIME * 0.008;
	vec3 spun = vec3(normal.x * cos(turn) - normal.z * sin(turn), normal.y, normal.x * sin(turn) + normal.z * cos(turn));
	float land = smoothstep(0.5, 0.56, cloudy(spun * 2.3 + 3.0));
	vec3 ground = mix(vec3(0.012, 0.06, 0.2), mix(vec3(0.07, 0.11, 0.05), vec3(0.24, 0.17, 0.1), cloudy(spun * 6.0)), land);
	float cloud = smoothstep(0.46, 0.72, cloudy(spun * vec3(3.4, 6.0, 3.4) + cloudy(spun * 5.0) * 1.6));
	float day = smoothstep(-0.12, 0.65, dot(normal, normalize(vec3(-0.75, 0.6, 0.35))));
	float rim = pow(1.0 - max(dot(-way, normal), 0.0), 3.0);
	vec3 color = mix(ground, vec3(0.85, 0.9, 0.95), cloud) * day * 1.5 + vec3(0.12, 0.36, 0.95) * rim * (0.15 + day);
	// A few cities, on the dark side.
	float lights = land * (1.0 - cloud) * (1.0 - day) * step(0.72, value_noise(spun * 90.0)) * step(0.5, value_noise(spun * 12.0));
	return color + vec3(1.0, 0.68, 0.3) * lights * 0.8;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = place.xz / PANEL;
	vec2 from_edge = 0.5 - abs(fract(at) - 0.5);
	vec2 soft = fwidth(at);
	vec2 seams = smoothstep(vec2(0.009) - soft, vec2(0.009) + soft, from_edge);
	float seam = seams.x * seams.y;
	float edge = smoothstep(0.0, 0.3, min(from_edge.x, from_edge.y));
	vec3 lit = mix(vec3(0.93, 0.98, 1.0), vec3(1.0, 0.86, 0.66), warmth) * mix(0.72, 1.0, edge) * glow;
	vec3 clear_view = vec3(0.0);
	if (stars > 0.001) {
		vec3 way = normalize(place - CAMERA_POSITION_WORLD);
		clear_view = below(vec3(place.x, 0.0, place.z), way);
	}
	// The panels clear one after another, not all at once.
	float order = hash(vec3(floor(at), 3.0));
	float cleared = smoothstep(order * 0.7, order * 0.7 + 0.3, stars);
	ALBEDO = mix(vec3(0.72), vec3(0.01), max(cleared, 1.0 - seam));
	EMISSION = mix(lit * 0.95 * seam, clear_view * mix(0.25, 1.0, seam) * 9.0, cleared);
	ROUGHNESS = mix(0.16, 0.05, cleared);
	SPECULAR = mix(0.5, 0.25, cleared);
}
