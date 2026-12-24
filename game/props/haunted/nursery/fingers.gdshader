shader_type canvas_item;
// Hands over your eyes. `shut` at 1 is dark, and lower lets the room show between the fingers.
uniform float shut = 1.0;

void fragment() {
	float bend = (UV.y - 0.5) * (UV.y - 0.5) * 0.22;
	float x = (UV.x + (UV.x > 0.5 ? -bend : bend)) * 8.0;
	float gap = abs(fract(x) - 0.5);
	float finger = smoothstep(0.0, 0.05, 0.5 - gap - (1.0 - shut) * 0.24);
	float red = smoothstep(0.1, 0.5, gap) * 0.09 * shut;
	COLOR = vec4(vec3(0.02, 0.012, 0.012) + vec3(red, red * 0.25, red * 0.2), mix(0.05, 0.995, finger));
}
