shader_type spatial;
// The chests of B13: oak boards and iron bands. The points' green is 1 for wood and 0 for iron, and
// their places in the picture of boards run along the grain. Light and `seen` are as in b13_stone.gdshader.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_clouds.gdshaderinc"
#include "b13_wheel.gdshaderinc"

uniform sampler2D board_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D board_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 leaf : source_color = vec3(0.52, 0.38, 0.15);
uniform bool many = false;
uniform vec2 seen = vec2(1.0, 0.0);
uniform float rim = 0.12;
uniform float bounce = 1.3;

varying vec3 own;
varying vec3 at;
varying vec3 facing;
varying vec3 grain; // The way the boards' picture runs, in the world.
varying flat vec4 mine;

void vertex() {
	mine = many ? INSTANCE_CUSTOM : vec4(seen, 0.5, 0.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX + (many ? mine.z * 37.0 : 0.0);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	grain = mat3(MODEL_MATRIX) * (abs(NORMAL.x) > 0.7 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
}

void fragment() {
	float openness = COLOR.r;
	float wood = step(0.5, COLOR.g);
	vec3 n = normalize(facing);
	vec3 soft3 = clouds(own * 9.0).xyz;
	float soft = soft3.x * 0.5 + soft3.y * 0.3 + clouds(own * 41.0).z * 0.2;
	vec3 side = normalize(grain - n * dot(grain, n) + vec3(1e-5));
	vec2 bump = (texture(board_normal, UV).xy * 2.0 - 1.0) * wood + (vec2(soft, soft3.z) - 0.5) * 0.5 * (1.0 - wood);
	vec3 bent = normalize(n + (side * bump.x + cross(n, side) * bump.y) * 0.8);
	float gray = dot(texture(board_color, UV).rgb, vec3(0.333));
	// Oak gone dark, paler where it is dry. Iron is near black, with rust where it lies deep.
	vec3 oak = mix(vec3(0.05, 0.025, 0.012), vec3(0.22, 0.12, 0.055), clamp(gray * 7.0 - 0.15, 0.0, 1.4)) * mix(0.75, 1.25, soft3.y);
	float rust = smoothstep(0.42, 0.62, soft + (0.8 - openness) * 0.2);
	vec3 iron = mix(vec3(0.05, 0.048, 0.046), vec3(0.17, 0.07, 0.028), rust);
	vec3 base = mix(iron, oak, wood) * mix(0.3, 1.0, openness) * mix(0.8, 1.2, mine.z);
	float gleams = mix(mix(1.0, 0.15, rust), 0.12, wood);
	float passes = finale_key_a.w > 0.0 ? wheel_passes(at, finale_key_a.xyz, wheel_way()) : 1.0;
	vec2 lit = vec2(mine.x * passes, mine.y);
	vec3 light = finale_light(at, bent, openness, lit, 0.15);
	light += wheel_bounce(at, bent, openness) * bounce;
	light += finale_key_a_color.rgb * vec3(1.0, 0.72, 0.36) * wheel_gleam(at) * 0.16 * clamp(dot(bent, normalize(wheel_at - at)), 0.0, 1.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 way = normalize(finale_key_a.xyz - at);
	vec3 way_b = normalize(finale_key_b.xyz - at);
	float shiny = pow(max(dot(bent, normalize(view + way)), 0.0), mix(34.0, 14.0, wood)) * lit.x;
	float shiny_b = pow(max(dot(bent, normalize(view + way_b)), 0.0), 20.0) * lit.y * exp(-distance(at, finale_key_b.xyz) * 0.08);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0) * smoothstep(-0.2, 0.5, dot(n, way));
	ALBEDO = base;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	AO = openness;
	AO_LIGHT_AFFECT = 0.6;
	METALLIC = 0.5 * (1.0 - wood) * (1.0 - rust);
	ROUGHNESS = mix(mix(0.42, 0.9, rust), 0.72, wood);
	SPECULAR = 0.35;
	EMISSION = base * light + openness * (finale_key_a_color.rgb * (shiny * gleams * vec3(0.16, 0.13, 0.09) + edge * rim * (lit.x * 0.8 + 0.2 * mine.x + 0.06) * mix(base, leaf, 0.3))
			+ finale_key_b_color.rgb * shiny_b * gleams * vec3(0.1, 0.08, 0.05));
}
