shader_type spatial;
// Loose stones, and those who are bent under theirs: rough marble that moves with the thing it is.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(0.93, 0.89, 0.83);
uniform vec3 lichen : source_color = vec3(0.50, 0.46, 0.36); // What grows on what faces up.
uniform float meters = 0.9;
uniform float depth = 0.8;
uniform vec2 seen = vec2(1.0);
uniform float rim = 0.0;

varying vec3 place;
varying vec3 at;
varying vec3 facing;
varying vec3 own;
varying vec3 spot;
varying float shape;

void vertex() {
	place = VERTEX / meters + vec3(0.37, 0.61, 0.13) * float(INSTANCE_ID);
	own = NORMAL;
	spot = VERTEX;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 w = pow(abs(normalize(own)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 grain = texture(rock_color, place.zy).rgb * w.x + texture(rock_color, place.xz).rgb * w.y + texture(rock_color, place.xy).rgb * w.z;
	float wide = dot(texture(rock_color, place.zy * 0.27).rgb * w.x + texture(rock_color, place.xz * 0.27).rgb * w.y + texture(rock_color, place.xy * 0.27).rgb * w.z, vec3(0.333));
	vec2 bump = (texture(rock_normal, place.zy).xy * w.x + texture(rock_normal, place.xz).xy * w.y + texture(rock_normal, place.xy).xy * w.z) * 2.0 - 1.0;
	// Chisel marks, pores and dirt, which are only seen from near.
	vec3 cut = normalize(own);
	float gloss;
	float metal = 0.0;
	vec3 up = normalize(vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y));
	vec3 carved = figure_carving(color, 0.0, COLOR.r, shape, spot, up, distance(CAMERA_POSITION_WORLD, at), 0.0, cut, gloss, metal);
	vec3 n = normalize(mat3(MODEL_MATRIX) * cut);
	vec3 side = normalize(cross(n, vec3(0.31, 0.90, 0.28)) + vec3(1e-12));
	n = normalize(n + (side * bump.x + cross(n, side) * bump.y) * depth);
	float open = COLOR.r;
	vec3 skin = grain * mix(vec3(0.62), vec3(1.55), wide) * carved;
	skin = mix(skin, lichen * (0.6 + wide), smoothstep(0.35, 0.9, n.y) * smoothstep(0.62, 0.40, wide) * 0.55);
	skin *= mix(vec3(0.70, 0.66, 0.63), vec3(1.0), smoothstep(0.1, 0.75, open));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	ALBEDO = skin;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = skin * finale_light(at, n, open, seen, 0.15) + skin * finale_key_a_color.rgb * rim * edge * seen.x * open;
}
