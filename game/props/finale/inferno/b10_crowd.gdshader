shader_type spatial;
// Those who wait at the river, and those before the castle: ash and torn cloth, cut as in an engraving.
// Each one's light is in its custom data: how much of the first key light it has, of the second at its
// feet and at its head, and how open it is around its feet. So a crowd is one dark mass with lit heads.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.3, 0.305, 0.28);
uniform vec3 wet : source_color = vec3(0.05, 0.055, 0.05); // Low down they are dark with mud and water.
uniform float rim = 0.5;
uniform float tall = 1.65;

varying vec3 at;
varying vec3 facing;
varying vec3 inside;
varying flat vec4 light;
varying flat float one;

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(i + vec3(1, 0, 0)), f.x), mix(grain(i + vec3(0, 1, 0)), grain(i + vec3(1, 1, 0)), f.x), f.y);
	float high = mix(mix(grain(i + vec3(0, 0, 1)), grain(i + vec3(1, 0, 1)), f.x), mix(grain(i + vec3(0, 1, 1)), grain(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	light = INSTANCE_CUSTOM;
	one = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.99, 78.23))) * 437.5);
	inside = VERTEX;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float far = distance(CAMERA_POSITION_WORLD, at);
	float open = COLOR.r;
	float up = clamp(inside.y / tall, 0.0, 1.0);
	// Weave and pores, which fade with distance.
	vec3 q = inside * vec3(34.0, 11.0, 34.0) + one * 40.0;
	float a = cloud(q);
	vec3 bent = normalize(n + vec3(a - cloud(q + vec3(0.6, 0, 0)), (a - 0.5) * 0.2, a - cloud(q + vec3(0, 0, 0.6))) * 0.7 * exp(-far * 0.12));
	float soft = cloud(inside * 4.0 + one * 30.0) * 0.6 + a * 0.4;
	vec3 base = color * mix(0.35, 1.3, one * one) * mix(0.6, 1.2, soft) * mix(0.2, 1.0, open);
	base = mix(wet, base, smoothstep(0.02, 0.38, up + (soft - 0.5) * 0.35));
	float around = open * open * mix(light.w, 1.0, up * up);
	vec2 seen = vec2(light.x, mix(light.y, light.z, smoothstep(0.25, 0.9, up)));
	vec3 lit = finale_light(at, bent, sqrt(around), vec2(0.0), 0.0) + finale_key(finale_key_a, finale_key_a_color.rgb, at, bent, 0.04) * seen.x
			+ finale_key(finale_key_b, finale_key_b_color.rgb, at, bent, 0.04) * seen.y;
	// The edge that is turned to a light burns.
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 2.5) * rim;
	lit += (finale_key(finale_key_a, finale_key_a_color.rgb, at, n, 0.5) * seen.x + finale_key(finale_key_b, finale_key_b_color.rgb, at, n, 0.5) * seen.y) * edge;
	ALBEDO = base;
	EMISSION = base * lit;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	AO = around;
	AO_LIGHT_AFFECT = 0.8;
}
