shader_type spatial;
// Lucifer and the giants: skin like weathered rock, and hide. Their own shadows are in the points' colors:
// red is how open a place is, green and blue how much of each key light reaches it, alpha how much is hide.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/props/finale/inferno/b18_hair.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(0.42, 0.45, 0.5);
uniform vec3 hide : source_color = vec3(0.30, 0.285, 0.30);
uniform float meters = 3.4;
uniform float faces = 0.0; // 1 for Lucifer's head: vermilion before, yellow on his right, black on his left.
uniform vec3 middle = vec3(0.0, 0.0, 1.2); // Of the head.
uniform float snow = 0.0; // Settled on whatever is level.
uniform float rime = 0.0; // Frost that climbs up from the ice.
uniform float ice = 0.0; // How high the ice stands, in the world.
uniform float mirror = 0.0; // 1 for the picture of it in the ice.
uniform float rim = 0.7;
uniform float bright = 1.0;
uniform float shine = 1.0;
uniform float from_front = 1.0; // How much of the second light he takes.

varying vec3 place;
varying vec3 facing;
varying vec3 own;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

void vertex() {
	own = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (mirror > 0.5) {
		place.y = 2.0 * ice - place.y;
		facing.y = -facing.y;
	}
}

void fragment() {
	float fades = 1.0;
	if (mirror > 0.5) {
		if (place.y < ice) {
			discard;
		}
		// Only a slanting look is thrown back.
		vec3 under = vec3(place.x, 2.0 * ice - place.y, place.z);
		vec3 look = normalize(CAMERA_POSITION_WORLD - under);
		fades = 0.03 + 0.85 * pow(1.0 - clamp(look.y, 0.0, 1.0), 4.0);
	}
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	vec3 stone = three(rock_color, p, w) * 0.65 + three(rock_color, p.zxy * 0.27 + 0.3, w.zxy) * 0.6;
	float gray = dot(stone, vec3(0.333));
	if (faces > 0.5 && own.y < 10.7 + 2.4 * texture(rock_color, vec2(atan(own.x, own.z) * 1.3, own.y * 0.05)).g + 0.6 * sin(atan(own.x, own.z) * 23.0)) {
		discard; // The beards end in tatters.
	}
	vec2 bx = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 by = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bz = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	float hair = COLOR.a;
	vec3 bent = normalize(n + (1.0 - hair * 0.6) * 0.85 * (vec3(0.0, bx.y, bx.x) * w.x + vec3(by.x, 0.0, by.y) * w.y + vec3(bz.x, bz.y, 0.0) * w.z));
	vec3 skin = color;
	if (faces > 0.5) {
		float around = atan(own.x - middle.x, own.z - middle.z);
		vec3 before = vec3(0.30, 0.040, 0.026);
		vec3 right = vec3(0.46, 0.40, 0.22);
		vec3 left = vec3(0.045, 0.043, 0.055);
		skin = mix(before, right, smoothstep(0.75, 1.05, -around));
		skin = mix(skin, left, smoothstep(0.75, 1.05, around));
		skin = mix(color, skin, smoothstep(12.5, 14.5, own.y));
		skin *= 0.55 + 0.9 * texture(rock_color, own.xy / 11.0 + own.z * 0.03).g * 1.6;
	}
	vec2 comb = vec2(abs(own.x) - own.z * 0.8, own.y) * 0.32;
	float strand = 0.5;
	if (hair > 0.02) {
		float fine = smoothstep(17.0, 4.0, distance(CAMERA_POSITION_WORLD, place));
		strand = hair_strands(comb, fine);
		vec3 across = normalize(cross(n, vec3(0.0, 1.0, 0.001)) + 0.0001);
		bent = normalize(bent + across * hair * clamp((strand - hair_strands(comb + vec2(0.008, 0.0), fine)) * 4.0, -0.8, 0.8));
	}
	vec3 albedo = mix(skin * (0.35 + gray * 2.1), hide * (0.12 + 2.1 * pow(strand, 1.8)), hair);
	float up = smoothstep(0.45, 0.85, bent.y + (gray - 0.35) * 0.5);
	float low = smoothstep(3.5, 0.0, place.y - ice + gray * 3.0 - 1.0);
	float white = clamp(up * snow + rime * low * (0.35 + 0.65 * smoothstep(-0.2, 0.5, bent.y)), 0.0, 1.0);
	albedo = mix(albedo, vec3(0.62, 0.72, 0.82), white * (1.0 - 0.6 * hair));
	vec3 light = finale_light(place, bent, COLOR.r, COLOR.gb * vec2(1.0, from_front), 0.12);
	vec3 view = normalize(CAMERA_POSITION_WORLD - (mirror > 0.5 ? vec3(place.x, 2.0 * ice - place.y, place.z) : place));
	vec3 eye = mirror > 0.5 ? vec3(view.x, -view.y, view.z) : view;
	vec3 way = normalize(finale_key_a.xyz - place);
	float edge = pow(1.0 - clamp(dot(bent, eye), 0.0, 1.0), 3.0);
	float glint = pow(max(dot(bent, normalize(eye + way)), 0.0), mix(26.0, 12.0, hair)) * (0.25 + 0.5 * hair) * shine;
	vec3 far_key = finale_key_a_color.rgb * COLOR.g * pow(clamp(1.0 - pow(distance(finale_key_a.xyz, place) / max(finale_key_a.w, 0.01), 2.0), 0.0, 1.0), 2.0);
	ALBEDO = albedo * fades;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = (albedo * light * bright + far_key * (glint * (0.12 + albedo) + rim * edge * (0.10 + albedo) * COLOR.r)) * fades;
}
