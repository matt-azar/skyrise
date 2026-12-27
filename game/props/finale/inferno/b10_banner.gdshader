shader_type spatial;
// The banner that never stands still.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5);

varying vec3 at;
varying vec3 facing;

float wave(vec2 uv, float t) {
	float out_ = uv.x;
	float bend = uv.y * 1.6;
	return (sin(out_ * 8.0 - t + bend) * 0.30 + sin(out_ * 17.0 - t * 1.7 + uv.y * 4.0) * 0.12 + sin(out_ * 31.0 - t * 2.3 - uv.y * 7.0) * 0.035) * sqrt(max(out_, 0.0))
			+ sin(uv.y * 15.0 + out_ * 5.0) * 0.05 * (1.0 - out_);
}

void vertex() {
	float t = TIME * 4.2;
	float e = 0.012;
	float here = wave(UV, t);
	vec2 slope = vec2(wave(UV + vec2(e, 0.0), t) - here, wave(UV + vec2(0.0, e), t) - here) / e / vec2(5.2, -2.3);
	VERTEX.z += here;
	VERTEX.y -= UV.x * UV.x * 0.55 + sin(UV.x * 6.0 - t * 0.8) * 0.12 * UV.x;
	NORMAL = normalize(vec3(-slope, 1.0));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	// Torn into long tatters, with holes.
	float torn = cloud(vec2(UV.y * 9.0, UV.x * 1.5)) * 0.55 + cloud(vec2(UV.y * 31.0, UV.x * 4.0)) * 0.45;
	float hole = cloud(UV * vec2(15.0, 7.0)) * 0.65 + cloud(UV * vec2(43.0, 21.0)) * 0.35;
	float edge = min(UV.y, 1.0 - UV.y) * 9.0;
	if (UV.x > 0.52 + 0.62 * torn || hole > 1.04 - 0.27 * UV.x || edge < hole * 0.8 - 0.25) {
		discard;
	}
	float weave = cloud(UV * vec2(260.0, 115.0)) * 0.25 + cloud(UV * vec2(7.0, 21.0)) * 0.75;
	vec3 cloth = color * mix(0.45, 1.15, weave);
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	ALBEDO = cloth;
	// Light comes through it from behind.
	EMISSION = cloth * (finale_light(at, n, 0.8, vec2(0.0, 1.0), 0.0) + finale_light(at, -n, 0.0, vec2(0.0, 1.0), 0.0) * 0.35);
	ROUGHNESS = 0.9;
}
