shader_type spatial;
// A petal of the white rose, with its rows of seats. All are one flat grid that is bent here.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "d95.gdshaderinc"

uniform vec3 heart = vec3(0.0, 34.0, 50.0);

varying vec3 at;
varying vec3 facing;
varying flat vec4 mine; // Whorl, turn, how many are in the whorl, seed.
varying flat float lit;

void vertex() {
	mine = INSTANCE_CUSTOM;
	float u = UV.x * 2.0 - 1.0;
	float v = UV.y;
	at = petal_at(mine.x, mine.y, mine.z, u, v);
	vec3 along = petal_at(mine.x, mine.y, mine.z, u + 0.02, v) - petal_at(mine.x, mine.y, mine.z, u - 0.02, v);
	vec3 up = petal_at(mine.x, mine.y, mine.z, u, min(v + 0.02, 1.0)) - petal_at(mine.x, mine.y, mine.z, u, max(v - 0.02, 0.0));
	facing = normalize(cross(up, along) + vec3(1e-12));
	facing *= sign(dot(facing, MIDDLE + vec3(0.0, 40.0, 0.0) - at));
	lit = petal_light(mine.x, mine.y);
	VERTEX = at;
	NORMAL = facing;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	float u = UV.x * 2.0 - 1.0;
	float v = UV.y;
	float t = mine.x / (WHORLS - 1.0);
	vec3 n = normalize(facing);
	vec3 way = normalize(heart - at);
	float turned = dot(n, way) * 0.5 + 0.5;
	// Deep between the petals, and behind the edge of the one before.
	float deep = smoothstep(0.12, 0.93, v + 0.1 * u * u);
	float behind = smoothstep(-1.02, -0.42, u);
	float edge = smoothstep(0.93, 0.985, v) + smoothstep(0.92, 0.975, abs(u)) * 0.7;
	float far = distance(eye, at);
	float fine = clamp(1.6 - far / 90.0, 0.0, 1.0);
	// Veins that run up the petal and spread.
	float fan = u * (14.0 + 6.0 * v) + cloud(vec2(u * 6.0, v * 5.0 + mine.w * 9.0)) * 1.6;
	float veins = abs(fract(fan) - 0.5) * 2.0;
	veins = smoothstep(0.0, 0.7, veins);
	float silk = cloud(vec2(u * 130.0, v * 6.0 + mine.w * 31.0)) * 0.6 + cloud(vec2(u * 40.0, v * 14.0)) * 0.4;
	// Six rows of seats: a step, and the shade below it.
	float row = (v - 0.46) / 0.092;
	float has_rows = step(0.0, row) * step(row, 3.7) * smoothstep(0.8, 0.7, abs(u));
	float step_ = fract(row);
	float bench = mix(1.0, 0.84 + 0.2 * smoothstep(0.0, 0.35, step_) - 0.2 * smoothstep(0.8, 1.0, step_), has_rows * smoothstep(-0.2, 1.4, row));
	float l = (0.16 + 0.84 * turned) * mix(0.1, 1.0, deep) * mix(0.42, 1.0, behind) * mix(1.0, 0.72, u * u * u * u) * bench;
	l *= mix(0.8, 1.06, u * u);
	l *= 0.76 + 0.26 * veins + 0.16 * (silk - 0.5) * (0.4 + fine);
	l += edge * 0.42 * (0.4 + 0.6 * behind);
	l *= mix(0.94, 1.08, mine.w) * beams(at);
	vec3 color = heaven(l);
	// Gold leaf where the petals fold, and light that comes through the thin lip.
	float gilt = smoothstep(0.0, 0.03, v - 0.925) * smoothstep(0.03, 0.0, v - 0.955);
	color = mix(color, vec3(1.5, 0.92, 0.32) * (0.35 + turned), gilt * 0.75 * (0.35 + 0.65 * behind));
	color += vec3(1.0, 0.62, 0.36) * smoothstep(0.6, 1.0, v) * (1.0 - deep * 0.6) * 0.1;
	color *= mix(vec3(0.98, 0.99, 1.04), vec3(1.16, 0.98, 0.76), smoothstep(0.0, 0.8, at.y / 110.0) * turned);
	// What is far off lies in more light.
	color = mix(color, vec3(1.25, 1.12, 0.95), (1.0 - exp(-max(far - 35.0, 0.0) * 0.0032)) * 0.26);
	// Without its light a petal is night, with the light of the city's hour along its lip.
	vec3 night = LAPIS * (0.07 + 0.16 * deep * turned) * bench + vec3(0.03, 0.028, 0.02) * (edge + gilt) * 0.05;
	ALBEDO = mix(night, color, lit);
}
