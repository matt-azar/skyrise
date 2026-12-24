shader_type spatial;
// Red, white and blue stripes that climb forever.
uniform float turns = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float s = fract(atan(at.x, at.z) / TAU * 2.0 + at.y * 5.0 - TIME * 0.45);
	vec3 c = vec3(0.86, 0.82, 0.74);
	c = mix(c, vec3(0.52, 0.03, 0.05), smoothstep(0.0, 0.02, s) - smoothstep(0.3, 0.32, s));
	c = mix(c, vec3(0.04, 0.09, 0.3), smoothstep(0.5, 0.52, s) - smoothstep(0.8, 0.82, s));
	ALBEDO = c;
	EMISSION = c * 0.55;
	ROUGHNESS = 0.15;
}
