shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Caesar's comet, on the dome.
#include "heavens_dome.gdshaderinc"

uniform float grow = 0.0;

varying float show;

void vertex() {
	vec3 at = on_dome(turn * normalize(VERTEX));
	show = above(at) * lit;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(mix(at, LAMP, 0.02), 1.0);
}

void fragment() {
	ALBEDO = comet(UV, grow) * show * (1.0 - storm * 0.45);
}
