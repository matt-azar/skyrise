shader_type spatial;
// The pool from above: bent by the ripples, bluer with depth, and a mirror far off.
render_mode cull_back, depth_draw_never, shadows_disabled;

#include "pool_water.gdshaderinc"

uniform sampler2D picture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;

varying vec3 world;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(at.xz);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 seen_at(vec2 uv, mat4 from_clip, mat4 to_world) {
	vec4 there = from_clip * vec4(uv * 2.0 - 1.0, textureLod(depth_picture, uv, 0.0).r, 1.0);
	return (to_world * vec4(there.xyz / there.w, 1.0)).xyz;
}

void fragment() {
	vec2 slope = lean(world.xz);
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	float away = length(CAMERA_POSITION_WORLD - world);
	// Far off the ripples are too small to see one by one.
	up = normalize(mix(up, vec3(0.0, 1.0, 0.0), smoothstep(8.0, 45.0, away) * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	vec3 straight = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float deep = clamp(length(straight - world), 0.0, 4.0);
	vec2 bend = (VIEW_MATRIX * vec4(up.x, 0.0, up.z, 0.0)).xy * vec2(1.0, -1.0);
	vec2 uv = clamp(SCREEN_UV + bend * deep * 0.24 / max(away + deep, 0.6), 0.001, 0.999);
	vec3 seen = seen_at(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if (seen.y > world.y + 0.02) { // Something standing in front of the water
		uv = SCREEN_UV;
		seen = straight;
	}
	vec3 base = vec3(0.0, ground, 0.0);
	float water = min(length(seen - world), 14.0);
	vec3 behind = textureLod(picture, uv, 0.0).rgb * exp(-LOSS * water * 1.25 * tint());
	vec3 glow;
	float hidden = haze(world - base, seen - base, water, glow);
	float facing = clamp(dot(normalize(CAMERA_POSITION_WORLD - world), up), 0.0, 1.0);
	float mirror = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.04;
	SPECULAR = 0.5;
	EMISSION = (behind * (1.0 - hidden) + glow) * (1.0 - mirror);
	ALPHA = 1.0;
}
