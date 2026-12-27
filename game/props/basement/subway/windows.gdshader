shader_type spatial;
// The windows of the little houses on the company's model. UV counts windows
// across and up, and UV2.x is the house's own number.
render_mode unshaded, shadows_disabled;

uniform float lit = 1.0;

void fragment() {
	vec2 cell = floor(UV);
	vec2 in_cell = fract(UV);
	float dice = fract(sin(dot(vec3(cell, UV2.x), vec3(12.99, 78.23, 37.72))) * 43758.55);
	vec2 edge = smoothstep(vec2(0.28, 0.22), vec2(0.34, 0.28), in_cell) * (1.0 - smoothstep(vec2(0.66, 0.72), vec2(0.72, 0.78), in_cell));
	float on = step(0.45, dice) * lit;
	ALBEDO = mix(vec3(0.03, 0.032, 0.035), vec3(1.0, 0.66, 0.3) * (0.7 + 0.9 * dice), on);
	// Far away, whole walls glow a little instead of glittering.
	vec2 step_size = fwidth(UV);
	float blur = smoothstep(0.25, 0.8, max(step_size.x, step_size.y));
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.66, 0.3) * 0.8, blur * lit);
	ALPHA = mix(edge.x * edge.y, 0.16, blur) * mix(0.75, 1.0, lit);
}
