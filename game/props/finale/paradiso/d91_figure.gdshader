shader_type spatial;
// Those who kneel round the bowl: red stone, a white edge from the beams, and lapis in the shadow.
render_mode cull_disabled;
#include "d91_cross.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.42, 0.06, 0.07);
uniform vec3 deep : source_color = vec3(0.13, 0.015, 0.05);
uniform vec3 shadow : source_color = vec3(0.05, 0.1, 0.38);
uniform float edge_light = 1.0;
uniform float together = 0.0; // While the sparks are everywhere, all of them are seen.
uniform float named = 0.0; // Lit from within for a moment, when his name is touched.

varying float raised_; // How raised or hollow the carving is.
varying vec3 carved_facing;
varying vec3 place;
varying vec3 at;
varying vec3 facing;

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	place = VERTEX;
	raised_ = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	carved_facing = NORMAL;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float openness = clamp(COLOR.r, 0.0, 1.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	// Between the locks and the toes are small folds whose back is seen though they face the eye. Turned
	// round like the inside of a cloak they would be dark dots.
	bool turn_round = !FRONT_FACING && dot(facing, view) < 0.0;
	vec3 normal = normalize(turn_round ? -facing : facing);
	vec3 way = normalize(cross_at.xyz - at);
	float soft = cloud(place * 4.0) * 0.4 + cloud(place * 21.0) * 0.3 + cloud(place * 83.0) * 0.3;
	float vein = smoothstep(0.05, 0.0, abs(cloud(place * 3.6 + soft * 0.8) - 0.5)) * 0.35;
	vec3 stone = mix(deep, color, 0.55 + 0.45 * smoothstep(0.28, 0.7, soft)) + vec3(0.35, 0.12, 0.12) * vein * 0.35;
	vec3 up_ = normalize(vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y));
	vec3 cut = normalize(turn_round ? -carved_facing : carved_facing);
	float polish_ = 1.0;
	float metal_ = 0.0;
	stone = figure_carving(stone, 0.5, openness, raised_, place, up_, distance(CAMERA_POSITION_WORLD, at), 0.0, cut, polish_, metal_);
	normal = normalize(mat3(MODEL_MATRIX) * cut);
	stone *= mix(0.5, 1.0, openness);
	float toward = dot(normal, way);
	float side = 1.0 - clamp(dot(normal, view), 0.0, 1.0);
	float rim = pow(abs(side), 2.6) * smoothstep(-0.35, 0.45, toward);
	rim *= 1.0 - smoothstep(0.6, 0.9, normal.y) * smoothstep(0.16, 0.06, place.y); // A cloak spread on the ground isn't an edge, though it is seen aslant.
	float full = smoothstep(0.15, 1.0, toward);
	float turned = smoothstep(0.25, -0.75, toward);
	vec3 light = finale_light(at, normal, openness, vec2(0.62, 1.0), 0.1) + beside_cross(at, normal);
	float glint = pow(max(dot(normal, normalize(view + way)), 0.0), 22.0);
	float ran = passing_wave(at);
	ALBEDO = stone;
	ROUGHNESS = 0.6;
	SPECULAR = 0.2;
	AO = openness;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = stone * light + cross_light * cross_energy * edge_light * openness * (rim * 1.25 + stone * full * 2.1 + glint * 0.22)
			+ shadow * turned * openness * (0.10 + 0.5 * pow(abs(side), 2.0)) + stone * finale_sky.rgb * 0.4
			+ (stone * 3.0 + cross_light * (rim + 0.06)) * ran * openness + (color * 1.6 + cross_light * rim * 0.8) * named * openness
			+ (stone * 1.7 + cross_light * pow(abs(side), 3.0) * 0.5) * together * openness;
	EMISSION = max(EMISSION, deep * 0.12); // The deepest hollows stay wine red, not black.
}
