shader_type spatial;
// The figure itself: pale where the light would fall, dark in the hollows,
// bright along the edges, and gone before it reaches the ground.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

#include "res://game/props/haunted/ghost.gdshaderinc"

uniform vec3 color : source_color = vec3(0.6, 0.84, 0.95);
uniform vec3 edge_color : source_color = vec3(0.62, 0.9, 1.0);
/// How much light it gives off. Lower in the dark, higher in bright rooms.
uniform float glow = 1.0;

void vertex() {
	rest = VERTEX;
	pose_ghost(VERTEX, NORMAL, COLOR);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.4);
	float cloud = wisps(rest, 0.0);
	float light = 0.22 + 0.78 * pow(clamp(0.5 + 0.5 * dot(n, normalize(vec3(-0.5, 0.75, 0.45))), 0.0, 1.0), 1.4);
	float pale = COLOR.r * light * mix(0.3, 1.0, COLOR.g);
	float thin = COLOR.b;
	vec3 lit = color * color * (0.02 + 1.0 * pale) + mix(color, vec3(1.0), 0.45) * pale * pale * 0.6;
	ALBEDO = (lit * (0.85 + 0.3 * cloud) + edge_color * edge * mix(1.1, 0.4, thin) * mix(0.35, 1.0, COLOR.g)) * glow;
	float solid = mix(0.52 + 0.3 * COLOR.r, 0.16, thin) + edge * 0.4;
	ALPHA = clamp(solid * mix(0.72, 1.08, cloud) * hem(rest, cloud), 0.0, 0.97) * smoothstep(0.0, 1.0, clamp(presence * 1.45 - cloud * 0.45, 0.0, 1.0));
}
