shader_type spatial;
// Gilded metal among the stars. It mirrors the sky of this level, which is what makes it gold and
// not yellow. Hollows are filled with lapis enamel.
#include "res://game/finale/finale_light.gdshaderinc"
#include "d94_heaven.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.31);
uniform vec3 enamel : source_color = vec3(0.035, 0.075, 0.36);
uniform float enameled = 1.0;
uniform float shine = 1.0;
uniform vec3 lamp = vec3(0.0); // The tower, once it is lit. Its light is warm.
uniform vec3 lamp_color = vec3(0.0);

varying vec3 at;
varying vec3 own;
varying vec3 facing;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float open = COLOR.r;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	float far = distance(CAMERA_POSITION_WORLD, at);
	float near = smoothstep(9.0, 1.0, far);
	// Beaten metal, close by.
	vec3 dent = vec3(cloud(own * 31.0), cloud(own * 31.0 + 17.0), cloud(own * 31.0 + 41.0)) - 0.5;
	n = normalize(n + dent * 0.05 * near);
	float wear = smoothstep(0.62, 0.80, cloud(own * 6.0) * 0.6 + cloud(own * 23.0) * 0.4);
	float hollow = enameled * smoothstep(0.72, 0.56, open);
	vec3 mirrored = heaven_mirror(reflect(-view, n), 4.0);
	vec3 toward = finale_key_a.w < 0.0 ? finale_key_a.xyz : normalize(finale_key_a.xyz - at);
	vec3 second = normalize(finale_key_b.xyz - at);
	float spot = pow(max(dot(n, normalize(view + toward)), 0.0), 42.0);
	float wide = pow(max(dot(n, normalize(view + toward)), 0.0), 7.0);
	float low = pow(max(dot(n, normalize(view + second)), 0.0), 9.0);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.0);
	vec3 light = finale_light(at, n, open, vec2(1.0), 0.2);
	vec3 to_lamp = lamp - at;
	float away = length(to_lamp);
	vec3 warm = lamp_color * clamp(dot(n, to_lamp / away) * 0.7 + 0.3, 0.0, 1.0) / (0.35 + away * away * 0.22);
	vec3 leaf_ = mix(gold, gold * vec3(0.62, 0.42, 0.34), wear * 0.55);
	vec3 metal = leaf_ * (mirrored * 2.3 * shine + light * 0.55 + warm) + leaf_ * finale_key_a_color.rgb * (spot * 2.2 + wide * 0.32) + leaf_ * finale_key_b_color.rgb * low * 0.7;
	metal += mix(leaf_, vec3(1.0), 0.5) * mirrored * edge * 1.2;
	vec3 glass = enamel * (light * 0.9 + warm * 0.6 + 0.05) + mirrored * (0.05 + edge * 0.6) + finale_key_a_color.rgb * spot * 0.35;
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(metal * mix(0.40, 1.0, open), glass, hollow);
}
