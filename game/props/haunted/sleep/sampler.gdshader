shader_type spatial;
render_mode cull_disabled;
// Linen, and as many of the stitches as have been made so far.
uniform sampler2D stitches : filter_linear_mipmap, repeat_disable;
uniform float made = 0.0; // 0 to 1.

void fragment() {
	vec4 thread = texture(stitches, UV);
	vec2 cells = UV * vec2(192.0, 224.0);
	float weave = 0.9 + 0.1 * sin(cells.x * 3.1416) * sin(cells.y * 3.1416);
	vec3 linen = vec3(0.56, 0.52, 0.42) * weave;
	float color = thread.b * 255.0;
	vec3 dye = color < 70.0 ? vec3(0.09, 0.07, 0.1) : color < 130.0 ? vec3(0.3, 0.16, 0.3) : color < 190.0 ? vec3(0.2, 0.26, 0.17) : vec3(0.55, 0.05, 0.06);
	float there = step(0.5, thread.a) * step(thread.r, made);
	ALBEDO = mix(linen, dye * (0.6 + 0.55 * thread.g), there);
	ROUGHNESS = 0.95;
}
