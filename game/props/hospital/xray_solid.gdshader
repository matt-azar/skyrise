shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Adds up what rays pass through: red for skins, blue minus green for what is between them.

uniform float deep = 1.0; // How far away the far side is.
uniform float metal = 0.0;

void fragment() {
	float slant = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float far = -VERTEX.z / deep;
	ALBEDO = vec3(min(0.05 / max(slant, 0.05), 0.5) * (1.0 + metal * 2.5), FRONT_FACING ? far : 0.0, FRONT_FACING ? 0.0 : far);
}
