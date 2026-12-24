shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// The moon from the moon box, on the dome. `phase` runs from 0, new, by 0.5, full, to 1.
#include "heavens_dome.gdshaderinc"

uniform float phase = 0.5;

varying float show;

void vertex() {
	vec3 way = turn * normalize(VERTEX);
	vec3 at = on_dome(way);
	show = above(at) * lit * (1.0 - cover(way) * 0.8);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(mix(at, LAMP, 0.016), 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * 2.2;
	float d = length(p);
	float disc = smoothstep(1.0, 0.96, d);
	float high = sqrt(max(1.0 - d * d, 0.0));
	vec3 sun = vec3(sin(phase * 6.28318), 0.0, -cos(phase * 6.28318));
	float day = smoothstep(-0.05, 0.12, dot(vec3(p, high), sun));
	float seas = smoothstep(0.42, 0.68, value(p * 1.7 + 4.2) * 0.65 + value(p * 4.0 + 1.3) * 0.35);
	vec3 face = vec3(1.0, 0.95, 0.83) * mix(0.95, 0.62, seas) * (0.035 + day);
	float full = 0.5 - 0.5 * cos(phase * 6.28318);
	float ring = exp(-max(d - 1.0, 0.0) * 5.0) * 0.16 * full * step(1.0, d) * smoothstep(2.2, 1.4, d);
	ALBEDO = (face * disc + vec3(0.7, 0.8, 1.0) * ring) * show;
	ALPHA = disc * show;
}
