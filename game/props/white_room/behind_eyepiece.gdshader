shader_type canvas_item;
// One round eyepiece, with the thin cross the makers added to stay polite and centered.

void fragment() {
	vec2 at = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float away = length(at);
	float edge = max(smoothstep(0.43, 0.46, away), 0.6 * smoothstep(0.26, 0.45, away));
	float line = min(abs(at.x), abs(at.y));
	float mark = (1.0 - smoothstep(0.0, 0.0014, line)) * step(0.2, away) * 0.5;
	COLOR = vec4(0.0, 0.0, 0.0, max(edge, mark));
}
