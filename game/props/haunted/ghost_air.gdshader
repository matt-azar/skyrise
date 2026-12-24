shader_type spatial;
// The cold light in the air close around a ghost.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

#include "res://game/props/haunted/ghost.gdshaderinc"

uniform vec3 color : source_color = vec3(0.32, 0.62, 0.8);
uniform float glow = 1.0;
/// Meters from the figure.
uniform float reach = 0.035;

void vertex() {
	rest = VERTEX;
	pose_ghost(VERTEX, NORMAL, COLOR);
	VERTEX += NORMAL * reach * (0.8 + 0.5 * sin(TIME * 0.9 + rest.y * 5.0 + rest.x * 6.0)) * stature;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float cloud = wisps(rest, 3.0);
	ALBEDO = color * glow;
	ALPHA = smoothstep(0.0, 0.55, facing) * (1.0 - 0.75 * facing) * smoothstep(0.25, 0.8, cloud) * hem(rest, cloud) * presence * 0.6;
}
