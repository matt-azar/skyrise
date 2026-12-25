shader_type spatial;
// Grass, flowers and trees of the mountain: darker at the root, moving in the wind from the sea.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"

uniform vec3 root : source_color = vec3(0.10, 0.13, 0.05);
uniform vec3 tip : source_color = vec3(0.46, 0.52, 0.22);
uniform float tall = 0.3;
uniform float sway = 0.09;
uniform float smoky = 1.0; // 0 for what stands far off, outside the smoke.
uniform float through = 0.5; // Light that comes through from behind.

varying vec3 at;
varying vec3 facing;
varying float up;
varying float tone;
varying vec3 own;

void vertex() {
	up = clamp(VERTEX.y / tall, 0.0, 1.0);
	vec3 base = MODEL_MATRIX[3].xyz;
	tone = fract(sin(dot(base.xz, vec2(12.9, 78.2))) * 43758.5);
	own = INSTANCE_CUSTOM.rgb;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 at_rest = at;
	float gust = sin(TIME * 0.9 + base.x * 0.35 + base.z * 0.22) + 0.5 * sin(TIME * 2.3 + base.x * 1.1 - base.z * 0.7) + 0.25 * sin(TIME * 5.1 + base.z * 3.0 + VERTEX.x * 9.0);
	at += vec3(-1.0, -0.15, 0.25) * sway * (0.6 + gust * 0.55) * up * up;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (finale_detail < 0.25) { // The same, without the work of turning the whole matrix round for each point.
		at_rest = at - at_rest;
		VERTEX += vec3(dot(MODEL_MATRIX[0].xyz, at_rest) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, at_rest) / dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, at_rest) / dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	} else {
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	}
}

void fragment() {
	vec3 leaf = mix(root, tip * mix(0.72, 1.25, tone), up);
	vec3 color = mix(leaf, own, step(0.02, own.r + own.g + own.b) * step(0.6, 1.0 - COLOR.r));
	vec3 n = normalize(facing);
	n = normalize(FRONT_FACING ? n : -n);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 light = finale_light(at, normalize(n + vec3(0.0, 0.7, 0.0)), mix(0.45, 1.0, up), vec2(1.0, 0.0), 0.5);
	vec3 sun = finale_key_a.w < 0.0 ? finale_key_a.xyz : normalize(finale_key_a.xyz - at);
	light += finale_key_a_color.rgb * pow(max(dot(-view, sun), 0.0), 3.0) * through * up;
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	vec3 made = color * light;
	float clear_ = 1.0;
	if (smoky > 0.5 && smoke_thick > 0.001) {
		vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
		made = made * smoke_shade(at) * smoke.a + smoke.rgb;
		ALBEDO *= smoke.a;
		clear_ = smoke.a;
	}
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, at), clear_);
	EMISSION = made;
}
