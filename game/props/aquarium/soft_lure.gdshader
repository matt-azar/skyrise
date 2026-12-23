shader_type spatial;
// The light at the end of the angler's line, and other small living lights.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

uniform vec3 color : source_color = vec3(0.35, 0.95, 0.85);
uniform float power = 1.0;

varying vec3 world;

void vertex() {
	// Always faces the camera.
	vec3 middle = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	world = middle + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float out_far = length(UV - 0.5) * 2.0;
	float core = exp(-out_far * out_far * 620.0) * 2.6;
	float halo = pow(max(1.0 - out_far, 0.0), 4.0) * 0.36;
	float water = inside_box(CAMERA_POSITION_WORLD, world, box_min, box_max);
	vec3 kept = exp(-vec3(1.4, 0.75, 0.6) * murk * water);
	ALBEDO = (mix(color, vec3(1.0), 0.75) * core + color * halo) * kept * power;
}
