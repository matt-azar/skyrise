shader_type spatial;
// What the water does to the picture for a swimmer. It hangs in front of the camera.
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;

#include "pool_water.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	vec3 base = vec3(0.0, ground, 0.0);
	vec3 seen = (INV_VIEW_MATRIX * vec4(there.xyz / there.w, 1.0)).xyz - base;
	vec3 eye = CAMERA_POSITION_WORLD - base;
	vec3 glow;
	float hidden = haze(eye, seen, water_between(eye, seen), glow);
	// Beams of light from above, slanting.
	vec3 way = normalize(seen - eye);
	float beam = 0.0;
	for (int i = 1; i <= 4; i++) {
		vec3 at = eye + way * min(water_between(eye, seen), 9.0) * (float(i) - 0.5) / 4.0;
		beam += textureLod(net_picture, (at.xz + (TOP - at.y) * vec2(0.3, 0.17)) * 0.16 + clock * 0.006, 2.0).r;
	}
	beam = pow(beam * 0.25, 3.0) * 0.55;
	ALBEDO = glow + vec3(0.25, 0.75, 1.0) * beam * hidden * above;
	ALPHA = hidden;
}
