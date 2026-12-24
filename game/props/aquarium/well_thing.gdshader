shader_type spatial;
// Things that go in and out of the Well. Above the water they are lit like
// anything else, and below it like everything in a tank. The vertex color's
// alpha says how much of it is metal.
render_mode fog_disabled, shadows_disabled;

#include "well_water.gdshaderinc"

uniform vec4 holes[6]; // Round holes in the bell's ball: which way, and how wide.
uniform vec3 hole_center;
uniform bool has_holes = false;
uniform float dim = 1.0; // Less than 1 for the bell, whose own lamp is very near.

varying vec3 world;
varying vec3 local;
varying vec3 normal_out;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (has_holes) {
		vec3 out_from = local - hole_center;
		for (int i = 0; i < 6; i++) {
			float along = dot(out_from, holes[i].xyz);
			if (along > 0.0 && length(out_from - holes[i].xyz * along) < holes[i].w) {
				discard;
			}
		}
	}
	float metal = COLOR.a;
	if (world.y < box_max.y) {
		vec3 normal = normalize(normal_out);
		float gloss = lamp_gloss(normal, world, CAMERA_POSITION_WORLD, 40.0);
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = well_water(COLOR.rgb * dim, normal, world, CAMERA_POSITION_WORLD, lamp_color * gloss * dim * mix(vec3(0.3), COLOR.rgb * 1.5, metal));
	} else {
		ALBEDO = COLOR.rgb;
		METALLIC = metal;
		ROUGHNESS = mix(0.32, 0.27, metal);
	}
}
