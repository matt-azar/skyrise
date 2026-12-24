shader_type canvas_item;
// The black round the view down a brass spyglass, a little soft and colored at the rim.

void fragment() {
	vec2 at = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float away = length(at);
	COLOR = vec4(vec3(0.05, 0.035, 0.015) * smoothstep(0.5, 0.47, away), max(smoothstep(0.445, 0.462, away), 0.5 * smoothstep(0.26, 0.46, away)));
}
