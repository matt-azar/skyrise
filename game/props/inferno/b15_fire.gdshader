shader_type spatial;
// Fire inside a wall. What is drawn is only the mouth of an opening, but the eye's ray goes on through it into a box as deep
// as the custom data say, past flames that fill it, to its glowing walls. So it can be looked at from the side, and costs only
// what is seen of it. Custom data: how strong (0 is an empty one with a few embers), a number of its own, and how deep in meters.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler3D lumps : repeat_enable, filter_linear;

varying flat vec3 eye;
varying flat vec3 size;
varying flat vec4 mine;
varying vec3 at;

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), INSTANCE_CUSTOM.b);
	mat3 turn = mat3(MODEL_MATRIX[0].xyz / size.x, MODEL_MATRIX[1].xyz / size.y, MODEL_MATRIX[2].xyz);
	eye = transpose(turn) * (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	at = vec3(VERTEX.x * size.x, VERTEX.y * size.y, 0.0);
	mine = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 way = normalize(at - eye);
	way.z = min(way.z, -0.001);
	vec3 low = vec3(-0.5 * size.x, 0.0, -size.z);
	vec3 high = vec3(0.5 * size.x, size.y, 1.0);
	vec3 safe = vec3(abs(way.x) < 1e-4 ? 1e-4 : way.x, abs(way.y) < 1e-4 ? 1e-4 : way.y, way.z);
	vec3 ends = max((low - at) / safe, (high - at) / safe);
	float to = min(ends.x, min(ends.y, ends.z));
	float far = distance(at, eye);
	float strong = mine.r;
	float seed = mine.g * 13.0;
	float time = TIME * (0.85 + 0.3 * mine.g);
	float alive = step(0.01, strong);
	// Where the ray ends: sooty iron, red hot low down.
	vec3 end = at + way * to;
	float up = end.y / size.y;
	vec3 grit = texture(lumps, end * vec3(1.3, 1.1, 1.3) + seed).rgb;
	float beat = 0.9 + 0.12 * sin(time * 7.1 + seed) + 0.08 * sin(time * 12.7 + seed * 2.0);
	float heat = exp(-up * 2.3) * (0.35 + 1.0 * grit.r) * beat;
	vec3 back = mix(vec3(0.30, 0.018, 0.003), vec3(1.0, 0.22, 0.03), smoothstep(0.25, 0.95, heat)) * heat * 0.7 * alive;
	back *= 0.55 + 0.45 * step(0.06, fract(end.y / size.y * 5.0 + 0.03)); // Seams between its bricks.
	// A bed of coals.
	float coal = texture(lumps, vec3(end.x * 2.3, time * 0.03, end.z * 2.3) + seed).g;
	float bed = 1.0 - smoothstep(0.0, 0.13, up);
	back = mix(back, mix(vec3(0.02, 0.006, 0.004), mix(vec3(0.30, 0.02, 0.003), vec3(1.0, 0.26, 0.04), alive), smoothstep(0.45, 0.8, coal + 0.15 * alive)), bed * mix(0.35 * smoothstep(0.62, 0.72, coal), 0.85, alive));
	vec3 total = vec3(0.0);
	float clear = 1.0;
	if (strong > 0.0) {
		float steps = finale_detail > 0.0 ? floor(mix(mix(9.0, 20.0, finale_detail), 5.0, smoothstep(3.0, 18.0, far))) : floor(mix(8.0, 4.0, smoothstep(3.0, 14.0, far)));
		float start = finale_detail > 0.0 ? fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584)))) : 0.5;
		float pace = to / steps;
		float tall = size.y * 0.92;
		// Small openings have finer flames.
		float fine = 1.0 / clamp(size.y, 0.5, 1.7);
		for (float i = 0.0; i < steps && clear > 0.04; i++) {
			vec3 p = at + way * (pace * (i + start));
			float h = p.y / tall;
			vec3 q = p * fine;
			vec3 bend = texture(lumps, vec3(q.x * 0.5, q.y * 0.34 - time * 0.36, q.z * 0.5) + seed).gbr - 0.5;
			q += bend * vec3(0.5, 0.25, 0.5) * (0.25 + h);
			float n = texture(lumps, vec3(q.x * 0.95, q.y * 0.36 - time * 0.66, q.z * 0.95) + seed * 1.7).r;
			// Lower toward the mouth, so that the seat of the fire is within.
			float body = 0.40 - h * 1.22 - 0.45 * smoothstep(-0.22, 0.0, p.z) + n * 1.05;
			float d = smoothstep(0.25, 0.60, body);
			if (d > 0.001) {
				float hot = d * (1.12 - 0.62 * h) * (0.55 + 0.6 * n);
				vec3 burns = mix(vec3(0.80, 0.028, 0.002), vec3(1.0, 0.10, 0.006), smoothstep(0.12, 0.6, hot));
				burns = mix(burns, vec3(1.0, 0.20, 0.018), smoothstep(0.55, 1.0, hot));
				float thick = pace * 3.4 * fine;
				total += clear * burns * d * (0.10 + 2.6 * hot * hot * hot) * (1.0 - exp(-thick));
				clear *= exp(-d * thick * 0.85);
			}
		}
		total *= mix(0.30, 0.42, clamp(strong, 0.0, 1.0));
		total /= 1.0 + 0.8 * total.r; // Orange to the last, not white.
	}
	ALBEDO = total + back * clear;
}
