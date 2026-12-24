shader_type spatial;
// Leaves, fans and tentacles, seen from both sides.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "scenery.gdshaderinc"

void vertex() {
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world = rest;
	if (sway > 0.0) {
		// Nothing pokes out through the glass.
		world = clamp(world + swayed(rest, COLOR.a), box_min + 0.02, box_max - 0.02);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	ALBEDO = surface(COLOR, UV, UV2, CAMERA_POSITION_WORLD, !FRONT_FACING);
}
