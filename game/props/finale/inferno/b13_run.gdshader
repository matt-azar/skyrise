shader_type spatial;
// Gold that runs like sand: coins and grains, falling down the sides of the stair.
render_mode cull_disabled, depth_draw_opaque;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D coins : source_color, repeat_enable, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0; // How much of it runs.
uniform float fast = 1.6;

varying vec3 at;
varying vec3 facing;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55);
}

float wave(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	// UV.x is along the edge and UV.y the way it has fallen, both in meters.
	float down = UV.y - TIME * fast * (0.8 + 0.4 * wave(vec2(UV.x * 1.5, 0.0)));
	float streams = wave(vec2(UV.x * 2.6, UV.y * 0.25)) * 0.6 + wave(vec2(UV.x * 9.0, down * 0.6)) * 0.4;
	float grains = wave(vec2(UV.x * 46.0, down * 17.0));
	float ends = smoothstep(0.0, 0.35, UV2.x) * smoothstep(1.0, 0.65, UV2.x);
	float there = streams * 0.75 + grains * 0.35 + (strength - 1.0) * 0.55 - (1.0 - ends) * 0.5;
	ALPHA = smoothstep(0.24, 0.34, there) * step(0.01, strength);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 gold = texture(coins, vec2(UV.x, down) * 1.3).rgb * vec3(1.0, 0.95, 0.75);
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 light = finale_light(at, n, 0.9, vec2(0.55, 1.0), 0.5);
	float spark = smoothstep(0.86, 1.0, grains);
	ALBEDO = gold;
	ROUGHNESS = 0.5;
	EMISSION = gold * light + (finale_key_b_color.rgb + finale_key_a_color.rgb * 0.3) * vec3(1.0, 0.8, 0.4) * spark * 0.35;
}
