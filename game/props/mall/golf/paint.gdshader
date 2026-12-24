shader_type spatial;
render_mode unshaded;
// Fluorescent paint under black light. The color is on the vertices, with its
// glow in alpha. `power` is the black light itself.
uniform float power = 1.0;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float shape = mix(0.42, 1.0, facing) * (0.8 + 0.2 * world.y);
	ALBEDO = COLOR.rgb * COLOR.a * shape * (0.03 + 0.97 * power);
}
