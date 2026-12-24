shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The light in the air: bright by the lamp, gone at the far end, soft at the sides.

uniform vec3 tint : source_color = vec3(1.0, 0.94, 0.8);
uniform float strength = 0.16;

void fragment() {
	float side = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint * strength * pow(side, 2.2) * pow(1.0 - UV.y, 1.6);
}
