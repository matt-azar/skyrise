shader_type spatial;
// Carved figures. The points' colors hold how open each place is, which darkens folds.
render_mode cull_disabled;
#include "finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.7, 0.65, 0.58);
uniform vec3 glow : source_color = vec3(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.75;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float veins : hint_range(0.0, 1.0) = 0.25;
uniform vec2 seen = vec2(1.0); // How much of the level's two key lights reaches it.
uniform float rim = 0.0; // Light along the outline, as in an engraving.

varying vec3 place;
varying vec3 at;
varying vec3 facing;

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
	place = VERTEX + MODEL_MATRIX[3].xyz * 0.37;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float openness = COLOR.r;
	float soft = cloud(place * 5.0) * 0.6 + cloud(place * 19.0) * 0.4;
	float vein = smoothstep(0.06, 0.0, abs(cloud(place * 3.2 + soft) - 0.5)) * veins;
	ALBEDO = color * mix(0.78, 1.1, soft) * (1.0 - vein * 0.45) * mix(0.35, 1.0, openness);
	AO = openness;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(roughness + (1.0 - openness) * 0.25 + (soft - 0.5) * 0.15, 0.05, 1.0);
	METALLIC = metal * mix(0.5, 1.0, openness);
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	vec3 light = finale_light(at, normal, openness, seen, 0.2);
	float edge = pow(1.0 - clamp(dot(normal, normalize(CAMERA_POSITION_WORLD - at)), 0.0, 1.0), 3.0);
	EMISSION = glow * openness + ALBEDO * light * (1.0 - metal * 0.5) + (finale_key_a_color.rgb * rim * edge) * seen.x * openness * color;
}
