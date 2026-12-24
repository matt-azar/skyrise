shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// One star for each copy. INSTANCE_CUSTOM is its place in the sky and its size in meters.
#include "heavens_dome.gdshaderinc"

uniform float pole = 0.0; // The first star swells when it has been found.

varying vec4 paint;
varying float bright;

void vertex() {
	vec3 way = turn * normalize(INSTANCE_CUSTOM.xyz);
	vec3 at = on_dome(way);
	float show = above(at) * (1.0 - cover(way)) * lit;
	float size = INSTANCE_CUSTOM.w * (INSTANCE_ID == 0 ? 1.0 + pole * 1.4 : 1.0);
	bright = show * (0.88 + 0.12 * sin(TIME * (2.0 + fract(float(INSTANCE_ID) * 0.37) * 3.0) + float(INSTANCE_ID)));
	paint = COLOR;
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(mix(at, LAMP, 0.012), 1.0);
	seen.xy += VERTEX.xy * size * step(0.001, show);
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	vec2 arm = abs(UV - 0.5) * 2.0;
	float body = exp(-d * d * 60.0) * 2.6 + exp(-d * 6.0) * 0.32;
	body += (exp(-arm.x * 60.0) + exp(-arm.y * 60.0)) * exp(-d * 4.5) * 0.4 * paint.a;
	ALBEDO = mix(paint.rgb, vec3(1.0), exp(-d * d * 60.0)) * body * bright * smoothstep(1.0, 0.7, d);
}
