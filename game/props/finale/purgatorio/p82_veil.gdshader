shader_type spatial;
// Smoke in front of a thing, laid over it as a second material, so that any thing can stand in the smoke.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
#include "p82_smoke.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
	ALBEDO = smoke.rgb;
	ALPHA = 1.0 - smoke.a * smoke_shade(at);
	PREMUL_ALPHA_FACTOR = 1.0;
}
