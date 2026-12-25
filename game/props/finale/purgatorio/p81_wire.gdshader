shader_type spatial;
// The iron wire through the lids. When `shine` goes from 0 to 1 it glows, loosens, falls and is gone.
#include "res://game/finale/finale_light.gdshaderinc"

uniform float shine : hint_range(0.0, 1.0) = 0.0;

varying float hot;
varying vec3 at;
varying vec3 facing;

void vertex() {
	float mine = fract(sin(dot(NODE_POSITION_WORLD, vec3(12.9, 7.1, 4.7))) * 4375.5) * 0.35;
	float t = clamp((shine * 1.35 - mine), 0.0, 1.0);
	hot = smoothstep(0.0, 0.3, t);
	float falls = smoothstep(0.4, 1.0, t);
	VERTEX += NORMAL * 0.0012 * hot * (1.0 - falls);
	VERTEX.xz *= 1.0 + falls * 0.06;
	VERTEX.y -= falls * falls * 0.75;
	VERTEX.z += falls * 0.30;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float gone = clamp(shine * 1.6 - 0.6, 0.0, 1.0);
	if (fract(sin(dot(floor(at * 260.0), vec3(12.99, 78.23, 37.72))) * 43758.55) < gone * 1.02) {
		discard;
	}
	vec3 iron = mix(vec3(0.075, 0.07, 0.075), vec3(0.16, 0.085, 0.05), 0.5 + 0.5 * sin(at.y * 900.0));
	ALBEDO = iron;
	ROUGHNESS = 0.45;
	METALLIC = 0.6;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float spot = pow(max(dot(normalize(facing), normalize(view + finale_key_a.xyz)), 0.0), 20.0);
	EMISSION = iron * finale_light(at, normalize(facing), 1.0, vec2(1.0), 0.2) * 1.5 + finale_key_a_color.rgb * spot * 0.35 + vec3(1.0, 0.72, 0.34) * hot * 7.0;
}
