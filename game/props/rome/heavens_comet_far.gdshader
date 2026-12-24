shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The same comet over Rome, on a card just under the painted sky. Thick weather hides it.
#include "heavens_dome.gdshaderinc"

uniform float grow = 1.0;

void fragment() {
	ALBEDO = comet(UV, grow) * (1.0 - smoothstep(0.35, 0.95, storm));
}
