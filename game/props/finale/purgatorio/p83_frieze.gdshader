shader_type spatial;
// The wall that the runners are in, its cornice and the columns: smooth marble. COLOR.a is 0 on the ground of
// the relief, which was painted blue once, as such walls were.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_light.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float meters = 2.2;
uniform float bright = 1.0;
uniform float depth = 0.35;
uniform float roughness : hint_range(0.0, 1.0) = 0.6;
uniform vec3 blue : source_color = vec3(0.17, 0.30, 0.47);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	bool low = finale_detail < 0.25; // On Low, layers that don't show are not read. High and Medium read them all.
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 stone = three(rock_color, at / meters, w);
	float a = atan(-at.z, at.x);
	float r = length(at.xz);
	vec3 slow = at.zxy / meters * 0.19 + 0.43;
	vec3 wide;
	if (low) {
		wide = texture(rock_color, vec2(a * 32.0, at.y + r) / meters * 0.19 + 0.43).rgb; // Laid round the wall.
	} else {
		wide = three(rock_color, slow, w.zxy);
	}
	vec3 color = stone * mix(0.8, 1.22, wide.g) * tint.rgb * bright;
	float ground = 1.0 - COLOR.a;
	// Blocks as long as a man, with hair-thin joints.
	float along = a * r / 2.7;
	float joint = 1.0 - smoothstep(0.002, 0.008 + fwidth(along), abs(fract(along) - 0.5) - 0.0);
	color *= 1.0 - 0.35 * joint;
	float streak = texture(rock_color, vec2(a * r * 0.21, at.y * 0.05)).g * 0.6 + texture(rock_color, vec2(a * r * 0.07, at.y * 0.015) + 0.3).g * 0.4;
	color *= mix(vec3(0.70, 0.71, 0.75), vec3(1.04), smoothstep(0.24, 0.50, streak + (1.0 - ground) * 0.04));
	// Paint keeps longest in the corners.
	float kept = smoothstep(0.30, 0.62, wide.r * 0.55 + (1.0 - COLOR.r) * 0.35 + streak * 0.35);
	color = mix(color, blue * mix(0.7, 1.3, stone.g) * mix(0.85, 1.15, wide.g), ground * mix(0.18, 0.80, kept));
	vec3 bent = n;
	if (low) {
		float dist = distance(CAMERA_POSITION_WORLD, at);
		if (dist < 16.0) { // Farther off it only shimmers.
			bent = normalize(n + depth * smoothstep(16.0, 9.0, dist) * three_bump(rock_normal, at / meters, w * vec3(1.0, 0.0, 1.0)));
		}
	} else {
		vec2 bump_x = texture(rock_normal, at.zy / meters).xy * 2.0 - 1.0;
		vec2 bump_z = texture(rock_normal, at.xy / meters).xy * 2.0 - 1.0;
		bent = normalize(n + depth * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_z.x, bump_z.y, 0.0) * w.z));
	}
	vec2 seen = vec2(COLOR.g * p83_bars(at + n * 0.02), COLOR.b);
	vec3 light = finale_light(at, bent, COLOR.r, seen, 0.12) + p83_bounce(at, bent) * mix(0.5, 1.0, COLOR.r);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float glint = pow(max(dot(bent, normalize(view + finale_key_a.xyz)), 0.0), 50.0) * seen.x;
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = roughness;
	SPECULAR = 0.35;
	AO = COLOR.r;
	EMISSION = color * light + finale_key_a_color.rgb * glint * 0.10;
}
