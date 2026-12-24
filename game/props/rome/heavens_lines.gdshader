shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The figures joining the stars, in thin gold. UV.x says which figure a line belongs to.
#include "heavens_dome.gdshaderinc"

uniform float drawn = 0.0;
uniform float chosen = -1.0;
uniform float glow = 0.0;

varying float show;

void vertex() {
	vec3 way = turn * normalize(VERTEX);
	vec3 at = on_dome(way);
	show = above(at) * (1.0 - cover(way) * 0.9) * lit * max(drawn * 0.3, abs(UV.x - chosen) < 0.5 ? glow : 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(mix(at, LAMP, 0.006), 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0, 0.76, 0.38) * show;
}
