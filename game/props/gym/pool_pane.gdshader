shader_type spatial;
// A thick window of the underwater gallery, seen from the dry side.
render_mode blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled;

#include "pool_water.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	vec3 base = vec3(0.0, ground, 0.0);
	vec3 seen = (INV_VIEW_MATRIX * vec4(there.xyz / there.w, 1.0)).xyz - base;
	vec3 eye = CAMERA_POSITION_WORLD - base;
	vec3 glow;
	float hidden = haze(world - base, seen, water_between(eye, seen), glow);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.05;
	SPECULAR = 0.35;
	EMISSION = glow;
	ALPHA = clamp(hidden + edge * 0.4, 0.0, 1.0);
}
