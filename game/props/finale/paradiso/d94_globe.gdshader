shader_type spatial;
// A globe of the sky, as Dürer meant his figures to be seen: from outside.
#include "res://game/finale/finale_light.gdshaderinc"
#include "d94_heaven.gdshaderinc"

varying vec3 at;
varying vec3 own;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = NORMAL;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	vec3 way = normalize(own);
	vec2 uv = heaven_uv(vec3(way.x, -way.z, way.y));
	float px = max(length(dFdx(way)), length(dFdy(way)));
	vec3 ink = textureLod(figures, uv, max(log2(max(px * 6144.0 / TAU, 1e-6)), 0.0)).rgb;
	vec3 light = finale_light(at, n, 1.0, vec2(1.0), 0.25);
	vec3 mirrored = heaven_mirror(reflect(-view, n), 3.0);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.5);
	vec3 toward = finale_key_a.w < 0.0 ? finale_key_a.xyz : normalize(finale_key_a.xyz - at);
	float spot = pow(max(dot(n, normalize(view + toward)), 0.0), 60.0);
	float drawn = clamp(max(ink.r, ink.b * 0.8), 0.0, 1.0);
	vec3 ground = vec3(0.012, 0.030, 0.17) * light * 1.6 + mirrored * (0.06 + edge * 0.7);
	vec3 metal = leaf * (mirrored * 1.8 + light * 0.9 + 0.10);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = mix(ground, metal, drawn) + leaf * ink.g * 0.03 + finale_key_a_color.rgb * spot * 0.8;
}
