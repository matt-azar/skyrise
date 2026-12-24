shader_type canvas_item;
// What the eyes see in a pair of opera glasses: two round windows that overlap,
// and lids that shut when the coin runs out.

uniform float aspect = 1.7778;
uniform float shut : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = (UV - 0.5) * vec2(aspect, 1.0);
	float left = length(at - vec2(-0.24, 0.0));
	float right = length(at - vec2(0.24, 0.0));
	float near = min(left, right);
	float dark = smoothstep(0.43, 0.475, near);
	dark = max(dark, smoothstep(0.2, 0.47, near) * 0.45);
	dark = max(dark, 1.0 - smoothstep(-0.02, 0.0, (1.0 - shut) * 0.52 - abs(at.y)));
	COLOR = vec4(vec3(0.006, 0.004, 0.003), dark);
}
