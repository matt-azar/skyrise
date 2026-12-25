shader_type spatial;
// The land of B13: finale_rock.gdshader with the wheel's shadow, trodden coins and gold in the rock.
#include "res://game/finale/finale_light.gdshaderinc"
#include "b13_wheel.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Coins.
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform vec4 leaf : source_color = vec4(0.35, 0.28, 0.13, 1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 0.8;
uniform float depth = 1.0;
uniform float shine = 0.0;

varying vec3 place;
varying vec3 facing;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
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
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w);
	near = mix(vec3(dot(near, vec3(0.333))), near, 0.25); // The texture is blue.
	float broad = cloud(place * 0.31) * 0.6 + cloud(place * 0.9) * 0.4;
	vec3 rock = near * mix(0.55, 1.6, broad) * tint.rgb * bright;
	rock = rock / (1.0 + dot(rock, vec3(0.8))); // The cracks are light, and shouldn't shout.
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	vec3 bent = normalize(n + depth * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z));
	// Gold: coins on the ground, leaf on what was cut, and thin veins in the rock.
	float far = distance(CAMERA_POSITION_WORLD, place);
	float gilt = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (broad - 0.5) * 0.35 + (dot(near, vec3(0.333)) - 0.15) * 0.4);
	float flat_ground = smoothstep(0.45, 0.65, n.y);
	vec2 c = place.xz / second_meters;
	vec2 c2 = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * place.xz / (second_meters * 1.37) + 0.31;
	float turned = smoothstep(0.42, 0.58, cloud(place * 1.1 + 7.0)); // Two layers hide that it repeats.
	vec3 coin = mix(texture(second_color, c).rgb, texture(second_color, c2).rgb, turned);
	vec2 stamp = mix(texture(second_normal, c).xy, texture(second_normal, c2).xy, turned) * 2.0 - 1.0;
	float coins = gilt * flat_ground;
	vec3 color = mix(rock, coin * second_tint.rgb * mix(0.55, 1.25, broad), coins);
	bent = normalize(mix(bent, normalize(n + vec3(stamp.x, 0.0, -stamp.y) * 1.1), coins));
	float wander = cloud(place * 1.1) * 0.35 + cloud(place * 5.0) * 0.12;
	float vein = (1.0 - smoothstep(0.002, 0.012 + 0.014 * cloud(place * 2.7), abs(cloud(place * 0.42 + wander) - 0.5))) * smoothstep(0.4, 0.6, cloud(place * 0.17 + 3.0)) * smoothstep(0.3, 0.5, cloud(place * 1.9 + 9.0)) * (1.0 - flat_ground);
	float gold = max(gilt * (1.0 - flat_ground) * smoothstep(0.25, 0.6, cloud(place * 2.3) + near.g), vein);
	color = mix(color, leaf.rgb * mix(0.4, 1.3, broad) * (0.6 + near.g), gold * 0.85);
	float passes = finale_key_a.w > 0.0 ? wheel_passes(place, finale_key_a.xyz) : 1.0;
	float seen = COLOR.g * passes;
	vec3 light = finale_light(place, bent, COLOR.r, vec2(seen, COLOR.b), 0.12);
	light += wheel_bounce(place, bent, COLOR.r);
	light += finale_key_a_color.rgb * vec3(1.0, 0.72, 0.36) * wheel_gleam(place) * 0.16 * COLOR.r * clamp(dot(bent, normalize(wheel_at - place)), 0.0, 1.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way = normalize(finale_key_a.xyz - place);
	vec3 way_b = normalize(finale_key_b.xyz - place);
	float metal = max(coins, gold);
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), mix(30.0, 60.0, metal)) * seen * exp(-far * 0.05);
	vec3 glow = finale_key_a_color.rgb * glint * mix(vec3(1.0, 0.8, 0.55) * shine, leaf.rgb * 2.6, metal);
	glow += finale_key_b_color.rgb * pow(max(dot(bent, normalize(view + way_b)), 0.0), 24.0) * COLOR.b * metal * leaf.rgb * 2.0 * exp(-distance(finale_key_b.xyz, place) * 0.08);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.85, 0.5, metal);
	SPECULAR = 0.3;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + glow;
}
