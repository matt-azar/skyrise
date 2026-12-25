shader_type spatial;
// Made by tools/finale/p82_shaders.py from figure_stone.gdshader. Don't edit it.
// Carved figures. The points' colors hold how open each place is, which darkens folds.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"

uniform vec3 color : source_color = vec3(0.7, 0.65, 0.58);
uniform vec3 glow : source_color = vec3(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.75;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float veins : hint_range(0.0, 1.0) = 0.25;
uniform vec2 seen = vec2(1.0); // How much of the level's two key lights reaches it.
uniform float shine = 0.0; // Polished or gilded: it mirrors what is above and below, and the first key light.
uniform float rim = 0.0; // Light along the outline, as in an engraving.

varying vec3 place;
varying vec3 at;
varying vec3 facing;

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(i + vec3(1, 0, 0)), f.x), mix(grain(i + vec3(0, 1, 0)), grain(i + vec3(1, 1, 0)), f.x), f.y);
	float high = mix(mix(grain(i + vec3(0, 0, 1)), grain(i + vec3(1, 0, 1)), f.x), mix(grain(i + vec3(0, 1, 1)), grain(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	place = VERTEX + MODEL_MATRIX[3].xyz * 0.37;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float openness = COLOR.r;
	float soft = cloud(place * 5.0) * 0.6 + cloud(place * 19.0) * 0.4;
	float vein = smoothstep(0.06, 0.0, abs(cloud(place * 3.2 + soft) - 0.5)) * veins;
	ALBEDO = color * mix(0.78, 1.1, soft) * (1.0 - vein * 0.45) * mix(0.35, 1.0, openness);
	AO = openness;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(roughness + (1.0 - openness) * 0.25 + (soft - 0.5) * 0.15, 0.05, 1.0);
	METALLIC = metal * mix(0.5, 1.0, openness);
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	vec3 light = finale_light(at, normal, openness, seen, 0.2);
	float edge = pow(1.0 - clamp(dot(normal, normalize(CAMERA_POSITION_WORLD - at)), 0.0, 1.0), 3.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 mirrored = mix(finale_ground.rgb, finale_sky.rgb, smoothstep(-0.35, 0.45, reflect(-view, normal).y));
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float spot = pow(max(dot(normal, normalize(view + way)), 0.0), 36.0);
	float near = finale_key_a.w < 0.0 ? 1.0 : pow(clamp(1.0 - pow(distance(finale_key_a.xyz, at) / max(finale_key_a.w, 0.01), 2.0), 0.0, 1.0), 2.0);
	EMISSION = glow * openness + ALBEDO * light * (1.0 - metal * 0.5) + (finale_key_a_color.rgb * rim * edge) * seen.x * openness * color
			+ color * (mirrored + finale_key_a_color.rgb * near * seen.x * spot) * shine * openness;
	float clear_ = 1.0;
	EMISSION *= smoke_shade(at);
	if (smoke_thick > 0.001) {
		vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
		EMISSION += ALBEDO * smoke_lit(at, normal, CAMERA_POSITION_WORLD) * COLOR.r;
		float kept = smoke.a;
		clear_ = smoke.a;
		ALBEDO *= smoke.a;
		SPECULAR *= smoke.a;
		EMISSION = EMISSION * kept + smoke.rgb;
	}
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, at), clear_);
}
