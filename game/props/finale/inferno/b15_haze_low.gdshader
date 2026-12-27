shader_type spatial;
// The smoke of b15_haze for Low. Nothing trembles, so it needs no copy of the view.
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, cull_disabled;
#include "b15_smoke.gdshaderinc"

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec3 way = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) - CAMERA_POSITION_WORLD;
	float far = length(way);
	vec4 smoke = b15_smoke(CAMERA_POSITION_WORLD, way / max(far, 0.001), min(far, 90.0), FRAGCOORD.xy, 5);
	ALBEDO = smoke.rgb;
	ALPHA = 1.0 - smoke.w;
	PREMUL_ALPHA_FACTOR = 1.0;
}
