shader_type spatial;
// A piece of ivory between the lathe's centers. The chisel changes `cut`, its radius at 48
// places from end to end. Where nothing was cut it is still a rough square joist.
uniform float cut[48];
uniform float long = 0.6;
uniform float polish : hint_range(0.0, 1.0) = 0.0;
uniform bool upright = false;
varying vec2 at;
varying float rough;

float radius(float along) {
	float place = clamp(along, 0.0, 1.0) * 47.0;
	int low = int(floor(place));
	return mix(cut[low], cut[min(low + 1, 47)], fract(place));
}

void vertex() {
	float along = UV.y;
	float angle = UV.x * TAU;
	float here = radius(along);
	float slope = (radius(along + 0.012) - radius(along - 0.012)) / (0.024 * long);
	vec2 way = vec2(cos(angle), sin(angle));
	rough = smoothstep(0.046, 0.05, here);
	float corner = 1.0 / max(abs(way.x), abs(way.y));
	float wide = here * mix(1.0, min(corner, 1.28) * 0.94, rough);
	vec3 place = vec3((along - 0.5) * long, way * wide);
	vec3 normal = normalize(vec3(-slope, way));
	normal = normalize(mix(normal, vec3(0.0, abs(way.x) > abs(way.y) ? vec2(sign(way.x), 0.0) : vec2(0.0, sign(way.y))), rough * 0.9));
	VERTEX = upright ? vec3(place.y, -place.x + long * 0.5, place.z) : place;
	NORMAL = upright ? vec3(normal.y, -normal.x, normal.z) : normal;
	at = UV;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	float grain = noise(vec2(at.x * 40.0, at.y * 7.0)) * 0.6 + noise(vec2(at.x * 90.0, at.y * 30.0)) * 0.4;
	float marks = sin(at.y * 900.0) * 0.5 + 0.5;
	vec3 clean = mix(vec3(0.66, 0.58, 0.43), vec3(0.78, 0.72, 0.58), grain);
	ALBEDO = mix(clean, vec3(0.42, 0.34, 0.22) * (0.8 + 0.4 * grain), rough) * mix(0.92 + 0.08 * marks, 1.0, max(polish, rough));
	ROUGHNESS = mix(mix(0.62, 0.24, polish), 0.85, rough);
}
