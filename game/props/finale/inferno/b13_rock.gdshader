shader_type spatial;
// The land of B13: finale_rock.gdshader with the wheel's shadow, trodden coins and gold in the rock.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_three.gdshaderinc"
#include "res://game/finale/finale_clouds.gdshaderinc"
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

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = three_sides(n);
	bvec3 shown = three_shown(w);
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w, shown);
	near = mix(vec3(dot(near, vec3(0.333))), near, 0.25); // The texture is blue.
	vec4 wide = clouds(place * 0.31);
	vec4 middle = clouds(place);
	float broad = wide.x * 0.6 + middle.x * 0.4;
	vec3 rock = near * mix(0.55, 1.6, broad) * tint.rgb * bright;
	rock = rock / (1.0 + dot(rock, vec3(0.8))); // The cracks are light, and shouldn't shout.
	vec3 bent = normalize(n + depth * three_bend(rock_normal, p, w, shown));
	// Gold: coins on the ground, leaf on what was cut, and thin veins in the rock.
	float far = distance(CAMERA_POSITION_WORLD, place);
	float gilt = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (broad - 0.5) * 0.35 + (dot(near, vec3(0.333)) - 0.15) * 0.4);
	float flat_ground = smoothstep(0.45, 0.65, n.y);
	float coins = gilt * flat_ground;
	vec3 color = rock;
	if (coins + fwidth(coins) > 0.0) {
		vec2 c = place.xz / second_meters;
		vec2 c2 = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * c / 1.37 + 0.31;
		float turned = smoothstep(0.42, 0.58, middle.y); // Two layers hide that it repeats.
		vec3 coin = mix(texture(second_color, c).rgb, texture(second_color, c2).rgb, turned);
		vec2 stamp = mix(texture(second_normal, c).xy, texture(second_normal, c2).xy, turned) * 2.0 - 1.0;
		color = mix(rock, coin * second_tint.rgb * mix(0.55, 1.25, broad), coins);
		bent = normalize(mix(bent, normalize(n + vec3(stamp.x, 0.0, -stamp.y) * 1.1), coins));
	}
	float gold = 0.0;
	if (flat_ground < 1.0) {
		vec4 fine = clouds(place * 2.3);
		float wander = middle.z * 0.35 + fine.w * 0.12;
		float vein = (1.0 - smoothstep(0.002, 0.012 + 0.014 * fine.y, abs(clouds(place * 0.42 + wander).x - 0.5))) * smoothstep(0.4, 0.6, wide.y) * smoothstep(0.3, 0.5, fine.z);
		gold = max(gilt * smoothstep(0.25, 0.6, fine.x + near.g), vein) * (1.0 - flat_ground);
		color = mix(color, leaf.rgb * mix(0.4, 1.3, broad) * (0.6 + near.g), gold * 0.85);
	}
	float seen = COLOR.g;
	if (finale_key_a.w > 0.0 && seen > 0.0) {
		seen *= wheel_passes(place, finale_key_a.xyz, wheel_way());
	}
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
