shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// The light a tube throws on the metal behind it: a soft ribbon. UV2.x runs across it from
// -1 to 1 and UV2.y is 1 at the ends of a tube.
#include "neon_light.gdshaderinc"
#include "neon_pass.gdshaderinc"

void fragment() {
	float near = 1.0 - clamp(length(UV2), 0.0, 1.0);
	ALBEDO = gas * lit * (near * near * 0.62 + pow(near, 8.0) * 0.5);
}
