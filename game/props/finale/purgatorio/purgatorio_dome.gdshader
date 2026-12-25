shader_type spatial;
// The sky of Purgatorio. It is drawn behind everything, wherever the player is.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
#include "purgatorio_sky.gdshaderinc"

varying vec3 way;

void vertex() {
	way = VERTEX;
	vec4 there = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX * 1000.0, 1.0);
	there.z = there.w * 0.0000001; // Far away is 0.
	POSITION = there;
}

void fragment() {
	ALBEDO = purgatorio_sky(normalize(way), 1.0);
}
