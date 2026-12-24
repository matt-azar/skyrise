shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Darkens what is behind it, more where the thing is seen edge on, as an X-ray does.

uniform vec3 tint : source_color = vec3(1.0, 0.75, 0.45);
uniform float thickness = 0.5;

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(vec3(1.0), tint, clamp(thickness * (0.45 + 0.9 * edge * edge), 0.0, 1.0));
}
