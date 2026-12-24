shader_type canvas_item;
// The dark round a bad candle: everything far from `middle` goes out.

uniform vec2 middle = vec2(0.5);
uniform float near = 0.15;
uniform float far = 0.7;
uniform float dark = 0.0;
uniform float shape = 1.78; // Wide over high.

void fragment() {
	vec2 away = (UV - middle) * vec2(shape, 1.0);
	float flicker = 1.0 + 0.03 * sin(TIME * 11.0) + 0.02 * sin(TIME * 27.0);
	COLOR = vec4(0.004, 0.003, 0.006, dark * smoothstep(near * flicker, far * flicker, length(away)));
}
