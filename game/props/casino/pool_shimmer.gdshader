shader_type spatial;
// The light of the pool, moving on the bar's ceiling, walls and floor.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "pool_water.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	vec2 from = max(abs(at.xz - vec2(14.9, 5.0)) - vec2(2.6, 4.4), vec2(0.0));
	float away = length(from);
	float line = net(at.xz * 1.5 + at.y * vec2(1.2, 1.35), 1.5);
	float fall = smoothstep(4.6, 0.0, away) / (1.0 + away * 0.5);
	ALBEDO = mix(vec3(0.04, 0.42, 0.50), vec3(0.6, 0.36, 0.08), gold) * (0.05 + 0.15 * line * line) * fall * (0.2 + 0.8 * lamps);
}
