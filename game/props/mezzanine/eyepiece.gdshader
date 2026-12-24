shader_type canvas_item;
// The black around two round eyepieces that almost overlap.

void fragment() {
	float wide = (1.0 / SCREEN_PIXEL_SIZE.x) / (1.0 / SCREEN_PIXEL_SIZE.y);
	vec2 at = (UV - 0.5) * vec2(wide, 1.0);
	float away = min(length(at - vec2(0.3, 0.0)), length(at + vec2(0.3, 0.0)));
	COLOR = vec4(0.0, 0.0, 0.0, max(smoothstep(0.44, 0.47, away), 0.55 * smoothstep(0.3, 0.46, away)));
}
