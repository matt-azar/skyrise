shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// The craft's shadow on the hangar's floor, and the light it lets fall there.

uniform float field = 0.0;
uniform vec3 violet : source_color = vec3(0.62, 0.50, 1.0);

void fragment() {
	float r = length(UV - 0.5) * 12.4;
	float dark = 0.62 * (1.0 - smoothstep(2.4, 5.9, r));
	float ring = exp(-pow((r - 3.0) / 0.8, 2.0)) + 0.5 * exp(-r * r / 6.0);
	float light = ring * field;
	ALBEDO = violet * light * 0.9;
	ALPHA = clamp(dark + light * 0.2, 0.0, 0.9);
}
