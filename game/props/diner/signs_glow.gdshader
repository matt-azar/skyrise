shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;
// The light a sign throws on what is behind it, from a blurred picture of its tubes.
uniform sampler2D shape : source_color, repeat_disable;
instance uniform float power = 1.0;

void fragment() {
	ALBEDO = texture(shape, UV).rgb * power * 0.75;
}
