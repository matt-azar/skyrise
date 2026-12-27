shader_type spatial;
// Letters cut into the cover of a tomb, and the ash that lies over them until a hand has wiped it off.
render_mode depth_draw_never, shadows_disabled;
#include "b15_fire.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D words : repeat_disable, filter_linear_mipmap_anisotropic; // White on black.
uniform vec2 size = vec2(3.0, 1.3);
uniform float wiped : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;
varying mat3 turn;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.55);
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

float ink(vec2 uv) {
	return texture(words, uv).r;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 e = vec2(0.006) / size;
	vec2 slope = vec2(ink(UV + vec2(e.x, 0.0)) - ink(UV - vec2(e.x, 0.0)), -(ink(UV + vec2(0.0, e.y)) - ink(UV - vec2(0.0, e.y))));
	vec2 p = UV * size;
	float lumps = cloud(p * 7.0) * 0.55 + cloud(p * 23.0) * 0.3 + cloud(p * 70.0) * 0.15;
	// Three strokes of the hand, from left to right.
	float row = floor(UV.y * 3.0);
	float reach = wiped * 3.6 - row * 0.9;
	float hand = smoothstep(0.0, 0.16, reach * 1.25 - UV.x + (lumps - 0.5) * 0.35);
	float edge = min(min(UV.x, 1.0 - UV.x) * size.x, min(UV.y, 1.0 - UV.y) * size.y);
	float ash = (1.0 - hand * smoothstep(0.02, 0.2, edge + (lumps - 0.5) * 0.12)) * smoothstep(0.22, 0.48, lumps + 0.22 + 0.2 * (1.0 - smoothstep(0.0, 0.2, edge)));
	float letter = ink(UV);
	// The ash has sunk into the letters, so they show under it.
	float sunk = smoothstep(0.1, 0.8, textureLod(words, UV, 2.5).r + (lumps - 0.5) * 0.5) * ash;
	vec3 normal = normalize(turn * normalize(vec3(slope * mix(1.3, 0.7, ash) + (vec2(cloud(p * 23.0 + 0.4), cloud(p * 23.0 + 7.0)) - 0.5) * 0.5 * ash, 1.0)));
	vec3 light = finale_light(at, normal, 1.0, vec2(0.6, 0.0), 0.2) + b15_light(at, normal, 1.0) * 1.6;
	// The stone is its own here: the cover behind it stands in the light of its fire, too bright to read on.
	float grit = cloud(p * 140.0);
	vec3 stone = mix(vec3(0.20, 0.17, 0.15) * (0.55 + 0.6 * lumps + 0.35 * grit), vec3(0.022, 0.016, 0.014), smoothstep(0.2, 0.7, letter + abs(slope.y) * 0.4));
	vec3 color = mix(stone, vec3(0.42, 0.38, 0.35) * (0.6 + 0.7 * lumps) * (1.0 - 0.62 * sunk), ash);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = color * light;
	ALPHA = smoothstep(0.0, 0.07, edge + (lumps - 0.5) * 0.05);
}
