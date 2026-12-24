shader_type spatial;
// Solid scenery. See scenery.gdshaderinc for what each corner carries.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "scenery.gdshaderinc"

void vertex() {
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world = rest;
	if (sway > 0.0) {
		world += swayed(rest, COLOR.a);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	ALBEDO = surface(COLOR, UV, UV2, CAMERA_POSITION_WORLD, false);
}
