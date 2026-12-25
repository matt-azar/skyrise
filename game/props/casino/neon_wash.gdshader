shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// The pool of color a lit sign throws on the gravel in front of it.
uniform vec3 color : source_color = vec3(1.0, 0.4, 0.3);
uniform float power = 0.0;

void fragment() {
	float far = clamp(length(UV - 0.5) * 2.0, 0.0, 1.0);
	float near = 1.0 - far;
	ALBEDO = color * power * near * near * 0.2;
}
