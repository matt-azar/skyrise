shader_type spatial;
// The people on 81: cloaks of the same stone they lean on, faces a little smoother and paler.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p81_livid.gdshaderinc"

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

void vertex() {
	place = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	grown = NORMAL;
}

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

void fragment() {
	float open = COLOR.r;
	vec3 n = normalize(grown);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	float gray = level(three(rock_color, p, w));
	float wide = level(three(rock_color, at.zxy * 0.063 + 0.37, w.zxy));
	vec3 color = livid(at, mix(0.02, 0.85, gray), wide * 0.75, 0.30, smoothstep(-0.3, 0.6, dot(normalize(facing), normalize(finale_key_a.xyz)))) * bright * mix(0.12, 1.0, open);
	vec3 facing_ = normalize(FRONT_FACING ? facing : -facing);
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	vec3 bent = normalize(facing_ + 0.75 * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_z.x, bump_z.y, 0.0) * w.z));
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
