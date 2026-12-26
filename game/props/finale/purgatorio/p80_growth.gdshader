shader_type spatial;
// Reeds, grass and flowers. The points' alpha is 1 at the root, and their green is 0 on petals.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform vec3 root : source_color = vec3(0.16, 0.2, 0.09);
uniform vec3 tip : source_color = vec3(0.55, 0.58, 0.3);
uniform vec3 petal : source_color = vec3(0.86, 0.8, 0.95);
uniform vec2 seen = vec2(0.8, 0.9);
uniform float sway = 0.12;
uniform float glow = 0.35; // Light that comes through the leaves.
uniform vec3 wind = vec3(-0.8, 0.0, 0.4);
uniform float thins = 0.0; // On Low, how far off the last of the tufts sinks into the ground. 0 keeps them all.

const float THINS_FROM = 6.0; // Meters. Here the first begins,
const float THINS_OVER = 3.0; // and takes this long.

varying vec3 at;
varying float each;

void vertex() {
	vec3 place = MODEL_MATRIX[3].xyz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	each = fract(sin(dot(place.xz, vec2(12.99, 78.23))) * 43758.55);
	float far = pow(abs(1.0 - COLOR.a), 1.6);
	float gust = 0.5 + 0.5 * sin(TIME * 0.5 + at.x * 0.13 - at.z * 0.11);
	float push = (0.35 + gust * 0.8 + 0.35 * sin(TIME * (1.7 + each) + each * 30.0 + at.x * 1.3) + 0.12 * sin(TIME * 5.3 + at.z * 6.0));
	vec3 moved = normalize(wind) * push * sway * far;
	moved.y -= length(moved) * 0.35;
	if (finale_detail < 0.25) {
		// One tuft after another shrinks away with the distance.
		float stays = thins > 0.0 ? clamp((mix(THINS_FROM, thins - THINS_OVER, each) + THINS_OVER - distance(CAMERA_POSITION_WORLD, place)) / THINS_OVER, 0.0, 1.0) : 1.0;
		at = mix(place, at + moved, stays);
		// What inverse(MODEL_MATRIX) gives for something turned and scaled, without working it out for every point.
		vec3 from = at - place;
		VERTEX = vec3(dot(MODEL_MATRIX[0].xyz, from) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz),
				dot(MODEL_MATRIX[1].xyz, from) / dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz),
				dot(MODEL_MATRIX[2].xyz, from) / dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	} else {
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at + moved, 1.0)).xyz;
		at += moved;
	}
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	n = normalize(vec3(n.x, abs(n.y) + 0.35, n.z));
	vec3 color = mix(root, tip, clamp(1.0 - COLOR.a + (each - 0.5) * 0.5, 0.0, 1.0)) * (0.8 + 0.4 * each);
	color = mix(petal * (0.85 + 0.3 * each), color, step(0.5, COLOR.g));
	vec3 light = finale_light(at, n, COLOR.r, seen, 0.5);
	vec3 view = normalize(at - CAMERA_POSITION_WORLD);
	vec3 way = normalize(finale_key_a.xyz);
	light += finale_key_a_color.rgb * pow(max(dot(view, way), 0.0), 6.0) * seen.x * glow * (1.0 - COLOR.a);
	ALBEDO = color;
	ROUGHNESS = 0.8;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = color * light;
}
