shader_type spatial;
// The wrathful, their ferryman, trees and wood: stone of one color, with slime up to the waist. A crowd gives each of its own its light.
render_mode cull_disabled, fog_disabled;
#include "b14_air.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform vec3 color : source_color = vec3(0.45, 0.46, 0.38);
uniform vec3 slime : source_color = vec3(0.05, 0.062, 0.03);
uniform float slimy = 0.75; // How high it reaches, in meters.
uniform float dirty = 1.0; // Slime in patches above that.
uniform float wood = 0.0; // Grain along it.
uniform float bark = 0.0; // Grooves that run upward.
uniform float gloss = 0.6;
uniform float crowd = 0.0;
uniform float glow_side = 0.0; // How much more of the city's red falls on them.
uniform vec3 seen = vec3(1.0);
uniform float clipped = 1.0; // Nothing of it is drawn under the water.
uniform float afloat = 0.0; // Something that moves keeps its marks.

varying vec3 at;
varying vec3 facing;
varying vec3 inside;
varying vec3 own;
varying vec3 own_normal;
varying float shape;
varying float ends; // Sawn across the grain.
varying flat vec3 reaches;
varying flat float likeness; // 1 for what hangs upside down under the water, which is seen only through ripples.

void vertex() {
	reaches = crowd > 0.5 ? INSTANCE_CUSTOM.rgb : seen;
	float over = sign(determinant(mat3(MODEL_MATRIX)));
	likeness = over < 0.0 ? 1.0 : 0.0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (over < 0.0) {
		at.y = 2.0 * base - at.y;
		facing.y = -facing.y;
	}
	own = VERTEX;
	own_normal = NORMAL;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	ends = smoothstep(0.4, 0.8, abs(NORMAL.z)) * wood;
	inside = VERTEX + (afloat > 0.5 ? vec3(0.0) : MODEL_MATRIX[3].xyz * 0.37);
}

void fragment() {
	float high = at.y - base;
	if (high < -0.01 && clipped > 0.5) {
		discard;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	if (dot(n, view) < 0.0 && !FRONT_FACING) {
		n = -n;
	}
	float far = distance(CAMERA_POSITION_WORLD, at);
	float fine = exp(-far * 0.1);
	vec3 q = inside * mix(vec3(13.0), vec3(16.0, 2.2, 16.0), bark);
	q = mix(q, inside * vec3(34.0, 34.0, 2.6), wood);
	float a = mix(b14_cloud3(q), 0.5, ends);
	bool plainly = finale_detail < 0.25 && likeness > 0.5;
	vec3 bent = n;
	if (!plainly && fine > mix(0.15, 0.0, finale_detail)) {
		bent = normalize(n + vec3(a - b14_cloud3(q + vec3(0.4, 0.0, 0.0)), 0.0, a - b14_cloud3(q + vec3(0.0, 0.0, 0.4))) * mix(mix(0.7, 1.8, bark), 0.22, wood) * fine * (1.0 - ends));
	}
	float soft = b14_cloud3(inside * 2.7) * 0.6 + a * 0.4;
	vec3 stone = color * mix(0.6, 1.2, soft) * mix(0.25, 1.0, COLOR.r) * mix(1.0, 0.55 + a * 0.8, max(bark, wood * 0.4));
	if (bark + wood < 0.01 && plainly) {
		stone *= mix(0.6, 1.0, COLOR.r);
	} else if (bark + wood < 0.01) {
		vec3 carved = normalize(FRONT_FACING ? own_normal : -own_normal);
		vec3 plain = carved;
		float worn;
		float metallic = 0.0;
		stone *= figure_carving(vec3(1.25), 0.0, COLOR.r, shape, own, vec3(0.0, 1.0, 0.0), far, fract(reaches.x * 7.0 + reaches.y * 3.0), carved, worn, metallic);
		vec3 marks_ = mat3(MODEL_MATRIX) * (carved - plain);
		marks_.y *= sign(determinant(mat3(MODEL_MATRIX)));
		bent = normalize(bent + marks_ / max(length(MODEL_MATRIX[0].xyz), 0.01));
	}
	// Slime, thick at the water and running down from the shoulders.
	float run = b14_cloud(vec2((inside.x + inside.z) * 15.0, inside.y * 1.6)) * 0.6 + a * 0.4;
	float dirt = smoothstep(0.45, 0.62, run * mix(0.35, 0.8, dirty) + 0.75 * (1.0 - smoothstep(0.0, slimy, high)) + (1.0 - COLOR.r) * 0.2 * dirty);
	stone = mix(stone, slime * mix(0.6, 1.4, soft), dirt * 0.92);
	// The furnace of the city, low over the water. It takes them from its own side and leaves the other black.
	vec3 to_city = normalize(finale_key_b.xyz * vec3(1.0, 0.0, 1.0) + vec3(0.0, base + 5.0, 0.0) - at);
	float aside = clamp(dot(bent, to_city) * 0.85 + 0.15, 0.0, 1.0);
	float thin = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 2.0);
	vec3 furnace = finale_key_b_color.rgb * glow_side * mix(0.35, 1.0, reaches.y) * (aside * aside * 1.1 + aside * thin * 0.9) * (0.35 + 0.65 * exp(-distance(at.xz, finale_key_b.xz) * 0.02));
	vec3 light = finale_light(at, bent, COLOR.r, reaches.xy, 0.12) + furnace * COLOR.r + b14_flames(at, bent, reaches.z, 0.15) * COLOR.r;
	vec3 back = reflect(-view, bent);
	float edge = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 3.5);
	float film = gloss * mix(0.5, 1.0, dirt) * COLOR.r;
	vec3 shine = b14_air(back) * (0.1 + 1.6 * edge) + finale_key_a_color.rgb * reaches.x * 0.035 * edge + finale_key_b_color.rgb * reaches.y * 0.02 * edge;
	if (!plainly) {
		shine += finale_key_a_color.rgb * reaches.x * 0.07 * pow(max(dot(back, normalize(finale_key_a.xyz - at)), 0.0), 22.0)
				+ finale_key_b_color.rgb * reaches.y * 0.05 * pow(max(dot(back, normalize(finale_key_b.xyz - at)), 0.0), 9.0)
				+ FLAME * reaches.z * flames[0].w * pow(max(dot(back, normalize(flames[0].xyz - at)), 0.0), 16.0) * 7.0 / (distance(flames[0].xyz, at) + 4.0)
				+ FLAME * vec3(0.5, 1.3, 1.6) * flames[2].w * pow(max(dot(back, normalize(flames[2].xyz - at)), 0.0), 16.0) * 1.2 / (distance(flames[2].xyz, at) + 0.5);
	}
	ALBEDO = stone;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
	EMISSION = b14_veil(stone * light + shine * film, CAMERA_POSITION_WORLD, at);
}
