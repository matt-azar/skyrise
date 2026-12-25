shader_type spatial;
// The faint lines in a block of ice that show what somebody could cut from it.
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled;

#include "ice.gdshaderinc"

void fragment() {
	if (inner > 0.0 && reach < inner - 0.0004) {
		discard;
	}
	// Every cut is a flat face, so the light catches each by itself.
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + VIEW * 1e-12);
	facet = dot(facet, VIEW) < 0.0 ? -facet : facet;
	vec2 way = abs(fract(grid / vec2(3.0, 4.0) + 0.5) - 0.5) * vec2(3.0, 4.0);
	vec2 wide = fwidth(grid) * 0.9;
	float line = max(1.0 - smoothstep(0.0, wide.x, way.x), 1.0 - smoothstep(0.0, wide.y, way.y));
	float edge = pow(1.0 - abs(dot(facet, VIEW)), 2.0);
	ALBEDO = vec3(0.08, 0.5, 0.55);
	ALPHA = 0.8 * clamp(line * 0.4 + edge * 0.35 + 0.05, 0.0, 0.7);
}
