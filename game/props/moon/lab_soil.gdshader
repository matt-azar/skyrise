shader_type spatial;
// Colored dust lying on the Moon's own surface. It is shaped and lit exactly like ground.gdshader.
render_mode ambient_light_disabled, specular_disabled, cull_back;

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 middle; // Of the floor, in the world.
uniform vec2 patch_at; // In plan.
uniform vec3 tint : source_color = vec3(0.60, 0.29, 0.13);

varying vec2 plan;
varying float lit;

void vertex() {
	plan = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - middle.xz;
	// A little nearer to the eye, so that the ground never shows through.
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(seen * 0.994, 1.0)).xyz;
}

void fragment() {
	vec4 map = texture(near_map, plan / NEAR_SIZE + 0.5);
	lit = map.b;
	vec3 fine = texture(detail, plan / 8.0).rgb;
	vec3 grit = texture(detail, plan / 1.7 + 0.3).rgb;
	vec2 slope = map.rg * 2.0 - 1.0 + (fine.rg * 2.0 - 1.0) * 0.42;
	slope = clamp(slope, -0.95, 0.95);
	vec3 normal = normalize(vec3(slope.x, sqrt(max(1.0 - dot(slope, slope), 0.02)), slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	// Long and ragged, with a few loose tongues.
	vec2 from = mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86)) * (plan - patch_at);
	float away = length(from / vec2(1.75, 0.95));
	float turn = atan(from.y, from.x);
	away += 0.10 * sin(turn * 3.0 + 1.0) + 0.07 * sin(turn * 7.0) + (fine.b - 0.5) * 0.9 + (grit.b - 0.5) * 0.7;
	float amount = 1.0 - smoothstep(0.45, 1.05, away);
	ALBEDO = tint * mix(0.75, 1.15, clamp(fine.b + (grit.b - 0.5) * 0.8, 0.0, 1.0));
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * vec3(0.030, 0.035, 0.045);
	ALPHA = amount * 0.94;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? lit : 1.0) * dust(NORMAL, LIGHT, VIEW) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : 2.0);
}
