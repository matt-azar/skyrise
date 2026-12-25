shader_type spatial;
// The bank of smoke as a whole: the far sides of the box it stands in.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
#include "p82_smoke.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
	ALBEDO = smoke.rgb;
	ALPHA = 1.0 - smoke.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
