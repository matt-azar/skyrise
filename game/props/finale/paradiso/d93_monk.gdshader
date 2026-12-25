shader_type spatial;
// The contemplatives in the niches: ivory cut with a chisel, with what is left of its gilding on whatever stands out.
render_mode ambient_light_disabled, cull_disabled;
#include "d93_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.94, 0.88, 0.77);
uniform float leaf = 0.5; // How much of it is still gilded.

varying vec3 at;
varying vec3 own;
varying vec3 own_facing;
varying vec3 facing;
varying vec3 turned; // Where own X points. MODEL_MATRIX is another one in fragment().
varying vec3 open_way;
varying float shape;
varying float gilt;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	own_facing = NORMAL;
	turned = normalize(mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0));
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec4 open_ = figure_open(NORMAL, UV2, CUSTOM0.xy);
	open_way = d93_turned(open_.xyz, turned);
	shape = open_.w;
}

void fragment() {
	// Where two sides of a thin edge meet, their normals can cancel each other.
	bool sound = length(own_facing) > 0.001 && length(facing) > 0.001;
	vec3 n = sound ? normalize(FRONT_FACING ? own_facing : -own_facing) : vec3(0.0, 1.0, 0.0);
	vec3 smooth_ = sound ? normalize(FRONT_FACING ? facing : -facing) : vec3(0.0, 1.0, 0.0);
	float open = clamp(COLOR.r, 0.0, 1.0);
	float seed = fract(dot(turned.xz, vec2(3.17, 7.31)));
	float cloud = d93_cloud(at * 2.3) * 0.45 + d93_cloud(at * 9.0) * 0.35 + d93_cloud(at * 31.0) * 0.2;
	vec3 w = abs(n);
	vec2 tilt;
	vec3 gold_ = d93_leaf(w.x > w.z ? own.zy : own.xy, 0.05, 0.35, cloud * 0.6, tilt);
	float gold = smoothstep(0.42, 0.56, leaf + shape * 0.35 + (cloud - 0.5) * 0.9 - (1.0 - open) * 0.35);
	float gloss;
	float metal = 0.0;
	vec3 color = figure_carving(mix(stone, gold_, gold), 0.15, open, shape, own, vec3(0.0, 1.0, 0.0), distance(CAMERA_POSITION_WORLD, at), seed, n, gloss, metal);
	color = mix(color, vec3(0.030, 0.060, 0.22), (1.0 - open) * (1.0 - open) * 0.6); // Lapis lies in the folds.
	vec3 bent = normalize(d93_turned(n, turned));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float rim = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 3.0);
	vec3 from = normalize(mix(bent, figure_side(open_way, smooth_), 0.4));
	vec3 seen = d93_mirror(reflect(-view, bent), 0.3) * 0.6;
	// The bright floor of the garth lights them from in front and below.
	vec3 garth = -normalize(vec3(at.x, 0.0, at.z)) * 0.94 + vec3(0.0, -0.34, 0.0);
	float front = max(dot(bent, garth), 0.0) * figure_reached(open_way, open, garth);
	ALBEDO = color * mix(1.0, 0.55, gold);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	gilt = gold;
	EMISSION = color * (d93_around(from, open * 0.8) * 0.72 + vec3(0.62, 0.48, 0.28) * front) * mix(1.0, 0.65, gold)
			+ seen * mix(vec3(0.02 + 0.08 * rim), color * 0.6, gold) * open * open * gloss;
	ROUGHNESS = 0.55;
}

#include "d93_sun.gdshaderinc"
