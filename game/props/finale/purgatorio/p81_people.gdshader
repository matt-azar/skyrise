shader_type spatial;
// The people on 81: cloaks of the same stone they lean on, faces a little smoother and paler.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "p81_livid.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float bright = 1.0;
uniform float meters = 0.85;
uniform vec3 glow : source_color = vec3(0.0); // Light from within, strongest in thin raised parts.
uniform float rim = 0.12;

varying vec3 place;
varying vec3 at;
varying vec3 facing;
varying vec3 grown;
varying float shape;

void vertex() {
	place = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	grown = NORMAL;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
}

// The carving without its marks, for figures too far off to show them on Low.
vec3 uncarved(vec3 color, float open, vec3 up, vec3 normal) {
	color *= 0.93 * mix(vec3(1.0), vec3(0.30, 0.26, 0.22), clamp(grime * (max(-shape, 0.0) * 1.1 + (1.0 - open) * 0.75 - 0.03), 0.0, 0.92));
	color *= 1.0 + wear * max(shape, 0.0) * 0.7;
	return mix(color, dust.rgb * 1.1, dust.a * smoothstep(0.35, 0.95, dot(normal, up)) * open);
}

void fragment() {
	bool low = finale_detail < 0.25; // High and Medium read everything.
	float dist = distance(CAMERA_POSITION_WORLD, at);
	float open = clamp(COLOR.r, 0.0, 1.0);
	// Where two sides of a thin edge meet, they can cancel each other.
	vec3 n = length(grown) > 0.001 ? normalize(grown) : vec3(0.0, 1.0, 0.0);
	vec3 w = pow(abs(n), vec3(4.0));
	w = sides_that_count(w);
	vec3 p = place / meters;
	float gray = level(three(rock_color, p, w));
	float wide;
	if (low) {
		vec3 q = at.zxy * 0.063 + 0.37;
		wide = level(texture(rock_color, vec2(q.x + q.y * 0.55, q.z - q.y * 0.55)).rgb);
	} else {
		wide = level(three(rock_color, at.zxy * 0.063 + 0.37, w.zxy));
	}
	vec3 color = livid(at, mix(0.02, 0.85, gray), wide * 0.75, 0.30, smoothstep(-0.3, 0.6, dot(facing / max(length(facing), 0.001), normalize(finale_key_a.xyz)))) * bright * mix(0.25, 1.0, open);
	// Chisel marks, pores and dirt, which are only seen from near.
	vec3 cut = FRONT_FACING ? n : -n;
	float gloss;
	float metal = 0.0;
	vec3 up = normalize(vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y));
	vec3 plain = low && dist > 7.0 ? uncarved(color, open, up, cut) : color;
	if (!low || dist < 10.0) {
		vec3 way = cut;
		vec3 made = figure_carving(color, 0.0, open, shape, place, up, dist, 0.0, way, gloss, metal);
		float kept = low ? smoothstep(10.0, 7.0, dist) : 1.0;
		color = low ? mix(plain, made, kept) : made;
		cut = low ? normalize(mix(cut, way, kept)) : way;
	} else {
		color = plain;
	}
	vec3 facing_ = normalize(mat3(MODEL_MATRIX) * cut);
	vec3 bent = facing_;
	if (!low || dist < 14.0) {
		vec3 bump;
		if (low) {
			bump = three_bump(rock_normal, p, vec3(w.x, 0.0, w.z)) * smoothstep(14.0, 9.0, dist);
		} else {
			vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
			vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
			bump = vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_z.x, bump_z.y, 0.0) * w.z;
		}
		bent = normalize(facing_ + 0.75 * bump);
	}
	vec3 light = finale_light(at, bent, open, vec2(1.0), 0.2);
	float edge = pow(1.0 - clamp(dot(bent, normalize(CAMERA_POSITION_WORLD - at)), 0.0, 1.0), 3.0);
	ALBEDO = color;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	EMISSION = color * light + finale_key_a_color.rgb * color * rim * edge * open + glow * open * open;
}
