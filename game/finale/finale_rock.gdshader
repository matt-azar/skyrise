shader_type spatial;
// Rock carved by tools/finale/rock.py. Its light is painted in the points' colors.
#include "finale_light.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Where the paint is 0.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0; // Lifts a dark texture.
uniform float meters = 3.0; // How wide the texture is.
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float second_depth = 1.0; // Of that, where the second texture shows.
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float second_roughness : hint_range(0.0, 1.0) = 0.9;
uniform vec2 seen = vec2(0.0); // Of the key lights, at least. For loose stones, which have no shadows painted in.
uniform float shine = 0.0; // Wet or polished: the keys glint on it.

varying vec3 place;
varying vec3 facing;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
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
	// A wider, turned copy hides that the texture repeats.
	vec3 near = three(rock_color, p, w);
	vec3 far = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec3 color = near * mix(vec3(0.75), vec3(1.35), dot(far, vec3(0.333))) * tint.rgb * bright;
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	float second = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (dot(near, vec3(0.333)) - 0.4) * 0.5);
	vec3 bent = n + depth * mix(1.0, second_depth, second) * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z);
	bent = normalize(bent);
	color = mix(color, three(second_color, place / second_meters, w) * second_tint.rgb, second);
	vec2 reaches = max(COLOR.gb, seen);
	vec3 light = finale_light(place, bent, COLOR.r, reaches, 0.12);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - place);
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 40.0) * shine * reaches.x * exp(-distance(CAMERA_POSITION_WORLD, place) * 0.09);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(roughness, second_roughness, second);
	SPECULAR = 0.3;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + finale_key_a_color.rgb * glint;
}
