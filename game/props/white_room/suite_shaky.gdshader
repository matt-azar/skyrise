shader_type canvas_item;
// Writing by a hand that is no longer steady. Every corner of every letter
// strays a little, always the same way.

uniform float amount = 2.0;

void vertex() {
	vec2 at = floor(VERTEX * 0.5);
	VERTEX += amount * vec2(
			sin(at.x * 0.73 + at.y * 1.31) + 0.6 * sin(at.x * 0.17),
			sin(at.x * 1.13 + at.y * 0.47) + 0.8 * sin(at.x * 0.061 + at.y));
}
