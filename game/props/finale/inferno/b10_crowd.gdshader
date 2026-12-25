shader_type spatial;
// Those who wait at the river, and those before the castle: ash and torn cloth, cut as in an engraving.
// Each one's light is in its custom data: how much of the first key light it has, of the second at its
// feet and at its head, and how open it is around its feet. So a crowd is one dark mass with lit heads.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform vec3 color : source_color = vec3(0.3, 0.305, 0.28);
uniform vec3 wet : source_color = vec3(0.05, 0.055, 0.05); // Low down they are dark with mud and water.
uniform float rim = 0.5;
uniform float tall = 1.65;

varying vec3 at;
varying vec3 facing;
varying vec3 inside;
varying flat vec4 light;
varying flat float one;
varying vec3 open_way;
varying float shape;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	vec4 open_ = figure_open(NORMAL, UV2, CUSTOM0.xy);
	open_way = mat3(MODEL_MATRIX) * open_.xyz;
	shape = open_.w;
	light = INSTANCE_CUSTOM;
	one = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.99, 78.23))) * 437.5);
	inside = VERTEX;
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float far = distance(CAMERA_POSITION_WORLD, at);
	float open = COLOR.r;
	float up = clamp(inside.y / tall, 0.0, 1.0);
	vec3 bent = normalize(FRONT_FACING ? facing : -facing);
	vec3 n = normalize(mat3(MODEL_MATRIX) * bent);
	float gloss;
	float metal = 0.0;
	vec3 base = figure_carving(color * mix(0.35, 1.3, one * one), 0.0, open, shape, inside, vec3(0.0, 1.0, 0.0), far, one, bent, gloss, metal);
	bent = normalize(mat3(MODEL_MATRIX) * bent);
	base = mix(wet, base, smoothstep(0.02, 0.38, up + (base.g - 0.15) * 0.8));
	float around = open * open * mix(light.w, 1.0, up * up);
	vec2 seen = vec2(light.x, mix(light.y, light.z, smoothstep(0.25, 0.9, up)));
	// Its own shadows.
	seen *= vec2(figure_reached(normalize(open_way), open, normalize(finale_key_a.xyz - at)), figure_reached(normalize(open_way), open, normalize(finale_key_b.xyz - at)));
	vec3 lit = finale_light(at, bent, sqrt(max(around, 0.0)), vec2(0.0), 0.0) + finale_key(finale_key_a, finale_key_a_color.rgb, at, bent, 0.04) * seen.x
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
