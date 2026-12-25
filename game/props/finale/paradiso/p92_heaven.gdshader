shader_type spatial;
// The sky of Jupiter: shells of silver round one place, engraved with rays, and in each a ring of
// small lights that turns, one ring this way and the next that way.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
#include "p92_heaven.gdshaderinc"

uniform sampler2D clouds : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform float glory = 0.0; // Light behind the eagle.

varying vec3 way;

float dice(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	way = VERTEX;
	VERTEX += CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec3 d = normalize(way);
	float angle = acos(clamp(dot(d, HEART), -1.0, 1.0));
	vec3 aside = normalize(cross(vec3(0.0, 1.0, 0.0), HEART) + vec3(1e-12));
	vec3 above = cross(HEART, aside);
	float turn = atan(dot(d, above), dot(d, aside)); // Round the heart.
	// Drifting veils, stretched along the shells.
	float veil = texture(clouds, vec2(turn * 0.32, angle * 0.55) + TIME * vec2(0.0011, 0.0)).r;
	float veil_b = texture(clouds, vec2(turn * 0.95 + 0.3, angle * 1.7) - TIME * vec2(0.0017, 0.0)).r;
	float cloud = veil * 0.65 + veil_b * 0.35;
	float shells = heaven_shell(angle);
	float which = floor(shells);
	float into = shells - which;
	vec3 color = heaven_soft(d);
	// Each shell is round like a bowl: bright where it begins, in the shade of the next at its end.
	float bowl = mix(1.12, 0.70, smoothstep(0.0, 1.0, into));
	bowl *= 1.0 - 0.22 * smoothstep(0.86, 1.0, into);
	float inner = smoothstep(0.4, 1.2, shells);
	color *= mix(1.0, bowl, inner * (1.0 - 0.35 * dusk));
	color *= mix(0.84, 1.14, smoothstep(0.25, 0.75, cloud));
	// Rays cut as an engraver would, finer in every second shell.
	float many = (mod(which, 2.0) < 0.5 ? 240.0 : 360.0);
	float line = turn / TAU * many * 3.0;
	float cut = abs(fract(line) - 0.5) * 2.0;
	float fine = clamp(1.3 - fwidth(line) * 1.6, 0.0, 1.0);
	float deep = (0.25 + 0.75 * smoothstep(0.1, 0.9, into)) * (0.5 + 0.5 * dice(vec2(floor(line), which)));
	color *= 1.0 - smoothstep(0.45, 0.95, cut) * 0.17 * deep * fine * inner;
	// A hair of gold where one shell ends.
	float wide = fwidth(shells);
	float hair = smoothstep(wide * 1.4 + 0.008, wide * 0.4 + 0.004, abs(into - 0.5) * -1.0 + 0.5);
	color = mix(color, mix(vec3(0.62, 0.42, 0.13), vec3(0.9, 0.7, 0.36), dusk) * (0.8 + 0.5 * cloud), hair * 0.72 * smoothstep(0.8, 1.8, shells));
	// The small lights: rows of birds in every shell from the third outward.
	if (shells > 2.0 && shells < 11.0) {
		float go = (mod(which, 2.0) < 0.5 ? 1.0 : -1.0) * TIME * 0.004;
		float rows = 3.0;
		float row = floor(into * rows);
		// Taken in the middle of the row, so that the cells are as many all through it.
		float round_ = max(sin(0.2 * pow(abs(which + (row + 0.5) / rows), 1.0 / 0.86)), 0.05);
		float cells = floor(round_ * 150.0);
		float at = (turn + go * (1.0 + row * 0.25)) / TAU * cells + row * 0.5;
		vec2 cell = vec2(floor(at), which * 7.0 + row);
		float luck = dice(cell);
		vec2 p = vec2(fract(at) - 0.5, fract(into * rows) - 0.5);
		p.x *= TAU * round_ / cells;
		p.y *= 0.2 / rows * 1.05;
		p += (vec2(dice(cell + 3.1), dice(cell + 7.7)) - 0.5) * vec2(0.014, 0.018);
		p /= 0.0125;
		float beat = sin(TIME * (2.0 + luck * 2.0) + luck * 40.0) * 0.18;
		float wing = abs(p.x);
		float bird = smoothstep(0.20, 0.06, abs(p.y + wing * wing * 0.75 * (0.7 + beat) - 0.12) + wing * 0.07) * smoothstep(1.0, 0.75, wing);
		float gleam = 0.6 + 0.4 * sin(TIME * 0.7 + luck * 60.0);
		float there = step(0.12, luck) * smoothstep(2.0, 3.0, shells) * smoothstep(11.0, 7.0, shells);
		vec3 body = mix(vec3(1.25, 1.2, 1.08), vec3(1.6, 1.3, 0.8), dusk);
		color = mix(color, body, bird * there * gleam * 0.85);
		color += mix(vec3(0.05), vec3(0.16, 0.12, 0.05), dusk) * exp(-dot(p, p) * 1.6) * there * gleam;
	}
	// The heart itself.
	float rays = 0.6 + 0.4 * sin(turn * 17.0 + sin(turn * 5.0) * 2.0) * sin(turn * 31.0 + TIME * 0.05);
	color += vec3(1.0, 0.94, 0.8) * (exp(-angle * angle * 22.0) * mix(0.16, 0.1, dusk) + exp(-angle * 3.4) * rays * (0.07 + 0.35 * glory));
	ALBEDO = color;
}
