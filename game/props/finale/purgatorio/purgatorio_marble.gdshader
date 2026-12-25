shader_type spatial;
// The marble of the mountain of Purgatorio: finale_rock.gdshader with beds that slope a little, a different
// warmth in each, dark thin joints between them and gray weather streaks down the cliffs. The second
// texture (grass, sand) shows where the paint is 0, and gathers along the joints and on flat places.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"
#include "res://game/props/finale/purgatorio/purgatorio_low.gdshaderinc"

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
uniform float bed = 1.7; // How thick the beds are. 0 has none, for floors and carved work.
uniform float joints = 1.0;
uniform float weather = 1.0;
uniform float growth = 0.5; // How much of the second texture creeps in beyond the paint.
uniform vec3 warm : source_color = vec3(0.97, 0.90, 0.81);
uniform vec3 cold : source_color = vec3(0.77, 0.79, 0.84);
uniform float shine = 0.0; // Wet or polished: the keys glint on it.

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 p = place / meters;
	// A wider, turned copy hides that the texture repeats.
	vec3 near = three(rock_color, p, w);
	bool low = purgatorio_is_low();
	vec3 far = low ? askew(rock_color, p * 0.23 + 0.37) : three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	vec3 color = near * mix(vec3(0.75), vec3(1.35), dot(far, vec3(0.333))) * tint.rgb * bright;
	float wide = dot(far, vec3(0.333));
	float joint = 0.0;
	float wall = 1.0 - smoothstep(0.45, 0.8, abs(n.y));
	if (bed > 0.0) {
		float layer = (place.y + place.x * 0.05 - place.z * 0.03 + (wide - 0.5) * 0.9 + (near.g - 0.6) * 0.12) / bed;
		float which = floor(layer);
		float into = layer - which;
		float kind = fract(sin(which * 12.9898) * 43758.55);
		float half_ = abs(fract(layer * 3.0 + kind) - 0.5) * 2.0; // Fainter beds inside each.
		joint = smoothstep(0.055, 0.0, min(into, 1.0 - into)) * joints * wall;
		color *= mix(vec3(1.0), mix(cold, warm, kind) * 1.28, 0.55);
		color *= 1.0 - 0.12 * smoothstep(0.86, 1.0, half_) * wall * joints;
		color *= 1.0 - 0.6 * joint;
	}
	vec2 run = w.x > w.z ? place.zy : place.xy;
	float runs = wall * weather;
	if (!low || runs + fwidth(runs) > 0.0) {
		float streak = texture(rock_color, run * vec2(0.083, 0.011) + 0.4).g;
		streak *= low ? 0.66 : texture(rock_color, run * vec2(0.31, 0.035)).g;
		color *= mix(vec3(1.0), vec3(0.60, 0.61, 0.66), smoothstep(0.52, 0.30, streak) * runs * 0.8);
	}
	float creep = growth * (joint * 0.45 + smoothstep(0.55, 0.9, n.y) * 0.35 * (1.0 - COLOR.r * 0.6) + (0.5 - wide) * 0.5);
	float second = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (dot(near, vec3(0.333)) - 0.4) * 0.5 - creep);
	vec3 bent = n;
	float away = distance(CAMERA_POSITION_WORLD, place);
	if (!low || away < 45.0) { // Farther off, a texture this fine only shimmers.
		bent += depth * mix(1.0, second_depth, second) * three_bump(rock_normal, p, w) * (low ? smoothstep(45.0, 30.0, away) : 1.0);
	}
	bent = normalize(bent);
	if (!low || second + fwidth(second) > 0.0) {
		color = mix(color, three(second_color, place / second_meters, w) * second_tint.rgb, second);
	}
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
