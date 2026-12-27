shader_type spatial;
render_mode cull_disabled; // The cloth of the bent ones is seen from inside at its hems.
// Loose stones, and those who are bent under theirs: rough marble that moves with the thing it is.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"
#include "p80_far.gdshaderinc"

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

// The normal picture from the sides that count, as its two values.
vec2 three_flat(sampler2D from, vec3 p, vec3 w) {
	bvec3 shown = greaterThan(w + fwidth(w), vec3(0.0));
	vec2 sum = vec2(0.0);
	if (shown.x) {
		sum += (texture(from, p.zy).xy * 2.0 - 1.0) * w.x;
	}
	if (shown.y) {
		sum += (texture(from, p.xz).xy * 2.0 - 1.0) * w.y;
	}
	if (shown.z) {
		sum += (texture(from, p.xy).xy * 2.0 - 1.0) * w.z;
	}
	return sum;
}

void fragment() {
	vec3 w = pow(abs(normalize(own)), vec3(5.0));
	w /= w.x + w.y + w.z;
	bool low = finale_detail < 0.25; // On Low, sides and layers that don't show are not read. High and Medium read them all.
	float far = distance(CAMERA_POSITION_WORLD, at);
	vec3 grain;
	float wide;
	vec2 bump = vec2(0.0);
	if (low) {
		w = sides_that_count(w);
		grain = three(rock_color, place, w);
		wide = dot(texture(rock_color, askew(place * 0.27)).rgb, vec3(0.333));
		if (far < 14.0) { // Farther off it only shimmers.
			bump = three_flat(rock_normal, place, w) * smoothstep(14.0, 8.0, far);
		}
	} else {
		grain = texture(rock_color, place.zy).rgb * w.x + texture(rock_color, place.xz).rgb * w.y + texture(rock_color, place.xy).rgb * w.z;
		wide = dot(texture(rock_color, place.zy * 0.27).rgb * w.x + texture(rock_color, place.xz * 0.27).rgb * w.y + texture(rock_color, place.xy * 0.27).rgb * w.z, vec3(0.333));
		bump = (texture(rock_normal, place.zy).xy * w.x + texture(rock_normal, place.xz).xy * w.y + texture(rock_normal, place.xy).xy * w.z) * 2.0 - 1.0;
	}
	// Chisel marks, pores and dirt, which are only seen from near.
	vec3 cut = normalize(own);
	float gloss;
	float metal = 0.0;
	vec3 up = normalize(vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y));
	vec3 carved;
	if (low) {
		carved = carved_low(color, COLOR.r, shape, spot, up, far, cut);
	} else {
		carved = figure_carving(color, 0.0, COLOR.r, shape, spot, up, far, 0.0, cut, gloss, metal);
	}
	vec3 n = normalize(mat3(MODEL_MATRIX) * cut) * (FRONT_FACING ? 1.0 : -1.0);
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
