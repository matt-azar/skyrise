shader_type canvas_item;
// The black around the round eyepiece of a spyglass.

uniform float closed = 0.0;

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float away = length((UV - 0.5) * vec2(wide, 1.0));
	float edge = mix(0.46, 1.4, closed);
	float dark = max(smoothstep(edge - 0.03, edge, away), 0.6 * smoothstep(edge - 0.2, edge, away));
	COLOR = vec4(0.0, 0.0, 0.0, dark);
}
