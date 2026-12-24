shader_type canvas_item;
// Darkness that gathers from the corners of the eye.
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float amount = 0.0;

void fragment() {
	float edge = smoothstep(0.1, 0.75, distance(UV, vec2(0.5)));
	COLOR = vec4(tint.rgb, clamp(amount * mix(0.72, 1.35, edge), 0.0, 1.0));
}
