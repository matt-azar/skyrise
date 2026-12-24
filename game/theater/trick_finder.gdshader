shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Looking through the film camera: a black tunnel with a four by three gate and
// marks scratched in the ground glass.

uniform float shown = 0.0;
uniform float blink = 0.0;
uniform float tall = 0.86; // Of the screen's height.

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float line(float from, float wide) {
	return smoothstep(wide, wide * 0.4, abs(from));
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) / tall * 2.0; // -1 to 1 up the gate.
	const vec2 HALF = vec2(4.0 / 3.0, 1.0);
	const float ROUND = 0.07;
	vec2 past = abs(p) - HALF + ROUND;
	float outside = length(max(past, vec2(0.0))) + min(max(past.x, past.y), 0.0) - ROUND;
	float black = smoothstep(-0.006, 0.004, outside);
	float marks = line(p.y, 0.003) * step(abs(p.x), 0.07) + line(p.x, 0.003) * step(abs(p.y), 0.07);
	vec2 corner = abs(p) - HALF * 0.88;
	marks += line(corner.x, 0.003) * step(corner.y, 0.0) * step(-0.1, corner.y) + line(corner.y, 0.003) * step(corner.x, 0.0) * step(-0.1, corner.x);
	float dim = 0.4 * smoothstep(0.75, 1.75, length(p));
	ALBEDO = vec3(0.004) + vec3(0.9, 0.86, 0.72) * clamp(marks, 0.0, 1.0) * (1.0 - black) * 0.5;
	ALPHA = clamp(max(black, max(dim, clamp(marks, 0.0, 1.0) * 0.45)), 0.0, 1.0) * shown;
	ALPHA = max(ALPHA, blink * shown);
}
