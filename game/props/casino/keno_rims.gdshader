shader_type canvas_item;
// Two round eyepieces, seen from inside.
uniform float shape = 1.78;

void fragment() {
	vec2 at = (UV - 0.5) * vec2(shape, 1.0);
	float near = min(length(at - vec2(0.27, 0.0)), length(at + vec2(0.27, 0.0)));
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.44, 0.48, near));
}
