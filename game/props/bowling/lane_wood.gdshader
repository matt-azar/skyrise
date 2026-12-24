shader_type spatial;
// The boards of a lane, from its own place in the lane: x across, z along, with
// the foul line at 0. Thirty-nine boards, darker arrows and dots let into them,
// and a coat of oil over the first twelve meters.

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// From 0 to 1: dims the wood and lights its edges for cosmic bowling.
uniform float cosmic : hint_range(0.0, 1.0) = 0.0;

const float BOARD = 0.02703;
const float HALF = 0.527;

varying vec3 spot;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float inside(float d) {
	float soft = max(fwidth(d), 0.0002);
	return 1.0 - smoothstep(-soft, soft, d);
}

float dot_at(vec2 p, vec2 at) {
	return inside(length((p - at) * vec2(1.0, 0.8)) - 0.0105);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 p = spot.xz;
	float across = (p.x + HALF) / BOARD;
	float board = floor(across);
	// Boards are laid end to end, each row starting somewhere else.
	float plank = floor(p.y / 2.6 + chance(vec2(board, 3.0)) * 7.0);
	float luck = chance(vec2(board, plank));
	vec3 wood = texture(grain, vec2(p.x * 0.8 + luck * 5.0, p.y * 0.35 + luck * 3.0)).rgb;
	// Pale maple where the ball lands and under the pins, warmer pine between.
	float maple = max(smoothstep(-5.0, -4.7, p.y), 1.0 - smoothstep(-17.6, -17.3, p.y));
	vec3 tint = mix(vec3(1.62, 1.32, 0.88), vec3(1.78, 1.62, 1.3), maple);
	vec3 color = wood * tint * mix(0.86, 1.1, luck);
	float seam = abs(fract(across) - 0.5) * 2.0;
	float seam_soft = fwidth(across) * 2.0;
	color *= 1.0 - 0.28 * smoothstep(1.0 - 0.09 - seam_soft, 1.0, seam) * (1.0 - smoothstep(0.3, 1.2, seam_soft));

	float mark = 0.0;
	if (p.y > 0.0) {
		for (int i = -3; i <= 3; i++) {
			mark = max(mark, dot_at(p, vec2(float(i) * BOARD * 5.0, 3.66)));
			mark = max(mark, dot_at(p, vec2(float(i) * BOARD * 5.0, 0.06)));
		}
	} else {
		for (int i = 3; i <= 14; i += (i == 5 ? 6 : 1)) {
			mark = max(mark, dot_at(vec2(abs(p.x), p.y), vec2(HALF - float(i) * BOARD * 1.15, -2.0)));
		}
		// Seven arrows, the middle one farthest away.
		for (int i = -3; i <= 3; i++) {
			vec2 q = p - vec2(float(i) * BOARD * 5.0, -4.86 + abs(float(i)) * 0.37);
			float body = max(abs(q.x) - q.y * 0.14, abs(q.y - 0.12) - 0.12);
			mark = max(mark, inside(body));
		}
	}
	color = mix(color, vec3(0.13, 0.045, 0.02), mark * 0.92);
	color = mix(color, vec3(0.02), inside(abs(p.y + 0.006) - 0.011));

	float oil = smoothstep(-12.6, -11.6, p.y) * (1.0 - smoothstep(-0.02, 0.0, p.y));
	ROUGHNESS = mix(0.27, 0.13, oil) + wood.r * 0.08;
	SPECULAR = 0.5;
	ALBEDO = color * mix(1.0, 0.22, cosmic);
	float edge = inside(abs(abs(p.x) - HALF + 0.012) - 0.006) * step(p.y, 0.0);
	EMISSION = cosmic * (edge * vec3(0.05, 1.5, 1.35) + mark * vec3(1.6, 0.35, 0.06));
}
