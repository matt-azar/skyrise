shader_type canvas_item;
// The black round a single eyepiece.

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float away = length((UV - 0.5) * vec2(wide, 1.0));
	COLOR = vec4(0.0, 0.0, 0.0, max(smoothstep(0.47, 0.49, away), 0.5 * smoothstep(0.34, 0.48, away)));
}
