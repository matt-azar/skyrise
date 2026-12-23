shader_type spatial;
// The light neon throws on the panel behind it.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D shape : source_color, hint_default_black, filter_linear;
uniform float power = 1.0;

void fragment() {
	ALBEDO = texture(shape, UV).rgb * power * 0.8;
}
