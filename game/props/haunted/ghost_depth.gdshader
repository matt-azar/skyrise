shader_type spatial;
// Unseen, and drawn first: keeps the far side of a ghost from showing through
// the near side, so that it looks like one figure and not a glass one.
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

#include "res://game/props/haunted/ghost.gdshaderinc"

void vertex() {
	rest = VERTEX;
	pose_ghost(VERTEX, NORMAL, COLOR);
}

void fragment() {
	if (presence < 0.06 || COLOR.b > 0.5 || hem(rest, wisps(rest, 0.0)) < 0.35) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
