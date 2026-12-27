shader_type spatial;
// Fire as a body, not a card. Each copy is a box over a tomb or a crack, and the eye's ray walks through it,
// from the first thing it meets to the last, so it can be looked at from the side, from above and between.
// Custom data: how strong, a number of its own, how high the flames go in meters, how much smoke.
render_mode unshaded, blend_premul_alpha, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform sampler3D lumps : repeat_enable, filter_linear;
uniform float fires : hint_range(0.0, 1.0) = 1.0;
uniform float haze = 0.012;

const float FLAME_TOP = 1.3; // How far up its height a flame can reach.

varying flat vec3 eye;
varying vec3 at;
varying flat vec3 size;
varying flat vec4 mine;
// Low takes few steps, the same for a whole flame and without chance in where they begin. Chance shows there as dots.
varying flat float steps_low;

void vertex() {
	mat4 back = inverse(MODEL_MATRIX);
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	eye = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * size;
	at = VERTEX * size;
	mine = INSTANCE_CUSTOM;
	float off = length(max(abs(eye - vec3(0.0, size.y * 0.5, 0.0)) - size * 0.5, vec3(0.0)));
	steps_low = floor(mix(9.0, 4.0, smoothstep(3.0, 16.0, off)));
}

void fragment() {
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	float wall = length(behind.xyz / behind.w);
	vec3 way = normalize(at - eye);
	vec3 low = vec3(-0.5, 0.0, -0.5) * size;
	float tall = mine.z * mix(0.4, 1.0, fires);
	vec3 high = vec3(0.5, 1.0, 0.5) * size;
	if (mine.w <= 0.0) {
		high.y = min(high.y, tall * FLAME_TOP); // Nothing is above it without smoke.
	}
	vec3 a = (low - eye) / way;
	vec3 b = (high - eye) / way;
	vec3 first = min(a, b);
	vec3 last = max(a, b);
	float from = max(max(first.x, max(first.y, first.z)), 0.05);
	float to = min(min(last.x, min(last.y, last.z)), wall);
	vec3 total = vec3(0.0);
	float clear = 1.0;
	if (to > from && fires > 0.0) {
		float steps = steps_low;
		float start = 0.5;
		if (finale_detail > 0.0) {
			steps = floor(mix(mix(8.0, 26.0, finale_detail), mix(3.0, 7.0, finale_detail), smoothstep(4.0, mix(16.0, 34.0, finale_detail), from)));
			start = fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))));
		}
		float pace = (to - from) / steps;
		float seed = mine.y * 13.0;
		float time = TIME;
		for (float i = 0.0; i < steps && clear > 0.03; i++) {
			vec3 p = eye + way * (from + pace * (i + start));
			float h = p.y / tall;
			vec2 side = abs(p.xz) / (size.xz * 0.5);
			float edge = 1.0 - max(side.x, side.y);
			// On Low waves do what the noise does otherwise.
			vec3 bend = finale_detail > 0.0 ? texture(lumps, vec3(p.x * 0.42, p.y * 0.3 - time * 0.42, p.z * 0.42) + seed).gbr - 0.5
					: 0.3 * sin(p.yzx * vec3(1.9, 2.3, 1.7) + vec3(-time * 2.6, 0.0, -time * 2.1) + seed);
			vec3 q = p + bend * vec3(0.42, 0.25, 0.42) * (0.3 + h);
			// Narrower toward the top, where it parts into tongues.
			float body = 0.42 - h * 1.05 - (1.0 - smoothstep(0.0, mix(0.8, 0.25, smoothstep(0.8, 1.4, tall)) + 0.55 * h, edge)) * mix(1.2, 0.75, smoothstep(0.8, 1.4, tall));
			float n = 0.0;
			if (body > -0.93) { // Below that nothing burns, whatever the picture says.
				n = texture(lumps, vec3(q.x * 0.62, q.y * 0.26 - time * 0.62, q.z * 0.62) + seed * 1.7).r;
			}
			body += n * 1.05;
			float d = smoothstep(0.12, 0.62, body);
			if (d > 0.001) {
				float heat = d * (1.15 - 0.62 * h) * (0.55 + 0.6 * n);
				vec3 burns = mix(vec3(0.95, 0.045, 0.004), vec3(1.0, 0.17, 0.015), smoothstep(0.15, 0.7, heat));
				burns = mix(burns, vec3(1.0, 0.42, 0.09), smoothstep(0.65, 1.15, heat));
				total += clear * burns * (d * (0.35 + 1.7 * heat * heat)) * pace * 1.9 * mine.x;
				clear *= exp(-d * pace * 1.9);
			}
			if (mine.w > 0.0 && h > 0.45) {
				float puff = texture(lumps, vec3(q.x * 0.3 + time * 0.02, q.y * 0.17 - time * 0.16, q.z * 0.3) + seed).b;
				float s = smoothstep(0.42, 0.9, puff + 0.12) * smoothstep(0.45, 1.1, h) * smoothstep(1.0, 0.55, p.y / size.y) * smoothstep(0.0, 0.45, edge) * mine.w;
				float soak = 1.0 - exp(-s * pace * 1.5);
				total += clear * soak * mix(vec3(0.30, 0.030, 0.007), vec3(0.028, 0.008, 0.005), smoothstep(0.6, 2.0, h)) * mine.x;
				clear *= 1.0 - soak;
			}
		}
	}
	float air = exp(-from * haze);
	ALBEDO = total * air * fires;
	ALPHA = (1.0 - clear) * air * fires;
	PREMUL_ALPHA_FACTOR = 1.0;
}
