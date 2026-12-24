shader_type spatial;
// A glass tube full of light: white hot in the middle and colored at the edges. Unlit, it is grey glass.
render_mode unshaded;

uniform vec3 tint : source_color = vec3(1.0, 0.45, 0.2);
uniform float power = 1.0;

void fragment() {
	float middle = pow(clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.5);
	vec3 lit = mix(tint * 1.15, mix(tint, vec3(1.0, 0.95, 0.88), 0.62) * 1.25, middle);
	vec3 dark = mix(vec3(0.10, 0.09, 0.09), vec3(0.26, 0.25, 0.24), middle);
	ALBEDO = mix(dark, lit, power);
}
