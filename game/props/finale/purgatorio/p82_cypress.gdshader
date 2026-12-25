shader_type spatial;
// The leaves of a cypress: small flames on flat pieces, dark inside and lit at their tips.
// The points' colors: how open, how much sun, a number for each piece, and how far out it is.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.07, 0.11, 0.06);
uniform vec3 green : source_color = vec3(0.24, 0.33, 0.17);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 at_rest = at;
	float gust = sin(TIME * 0.8 + at.x * 0.35 + at.z * 0.22) + 0.5 * sin(TIME * 2.0 + at.x * 1.1 - at.z * 0.7);
	at += vec3(-0.05, 0.0, 0.015) * gust * VERTEX.y * VERTEX.y + vec3(0.006, 0.004, -0.006) * sin(TIME * 5.0 + COLOR.b * 40.0) * COLOR.a;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (finale_detail < 0.25) { // The same, without the work of turning the whole matrix round for each point.
		at_rest = at - at_rest;
		VERTEX += vec3(dot(MODEL_MATRIX[0].xyz, at_rest) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, at_rest) / dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, at_rest) / dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	} else {
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	}
}

void fragment() {
	// Fine scaly twigs, feathered at the edge.
	float s = abs(UV.x - 0.5) * 2.0;
	float comb = abs(fract((UV.y * 7.0 - s * 2.6) + COLOR.b * 3.0) - 0.5) * 2.0;
	float thread = abs(fract(UV.x * 4.0 + COLOR.b * 5.0 + 0.12 * sin(UV.y * 20.0)) - 0.5) * 2.0;
	if (UV.y > 0.02 && max(s, UV.y) > 0.35 + 0.35 * comb + 0.30 * thread) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 sun = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	vec3 color = mix(deep, green * mix(0.75, 1.25, COLOR.b), COLOR.a * (0.35 + 0.35 * comb + 0.45 * thread));
	color = mix(color, vec3(0.20, 0.17, 0.09), step(0.94, COLOR.b) * 0.5);
	vec3 light = finale_light(at, n, COLOR.r, vec2(COLOR.g, 0.3), 0.3);
	light += finale_key_a_color.rgb * COLOR.g * COLOR.a * 0.35 * pow(max(dot(-view, sun), 0.0), 2.0);
	vec3 made = color * light * smoke_shade(at);
	ALBEDO = color;
	float clear_ = 1.0;
	if (smoke_thick > 0.001) {
		vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
		made = made * smoke.a + smoke.rgb;
		ALBEDO *= smoke.a;
		clear_ = smoke.a;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.15 * clear_;
	EMISSION = made;
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, at), clear_);
}
