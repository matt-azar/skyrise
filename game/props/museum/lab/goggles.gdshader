shader_type canvas_item;
// The view through safety goggles: a yellow cast and two round-cornered lenses.

void fragment() {
	vec2 at = (UV - 0.5) * vec2(1.0, 1.0 / 1.0);
	float edge = smoothstep(0.38, 0.62, length(at * vec2(0.92, 1.12)));
	float nose = smoothstep(0.09, 0.02, abs(at.x) + max(0.0, 0.3 - at.y) * 0.4);
	COLOR = vec4(mix(vec3(0.75, 0.72, 0.3), vec3(0.05, 0.06, 0.03), max(edge, nose)), 0.07 + max(edge * 0.85, nose * 0.7));
}
