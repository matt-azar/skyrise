shader_type spatial;
// Inside the fire, "into molten glass": still, pale, with a slow light that climbs in it.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float bright = 1.0;
uniform float dim = 0.0; // For faces, which are only just there.

varying vec3 at;
varying vec3 facing;

float lump(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 k = vec4(dot(i, vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 0, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(0, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7)));
	vec4 c = mix(fract(sin(k) * 43758.5), fract(sin(k + 37.7) * 43758.5), f.z);
	return mix(mix(c.x, c.y, f.x), mix(c.z, c.w, f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = 1.0 - clamp(dot(n, view), 0.0, 1.0);
	float open = COLOR.r;
	vec3 q = vec3(at.x * 1.3, at.y * 0.45 - TIME * 0.12, at.z * 1.3);
	float veil = lump(q + lump(q * 2.0) * 0.8);
	float thread = smoothstep(0.10, 0.0, abs(lump(q * vec3(2.6, 1.0, 2.6) + 7.0) - 0.5));
	float deep = pow(abs(open), 1.6);
	vec3 color = mix(vec3(0.72, 0.30, 0.05), vec3(1.0, 0.72, 0.32), deep);
	color = mix(color, vec3(1.0, 0.90, 0.68), clamp(0.15 + 0.30 * n.y + 0.75 * veil * deep, 0.0, 1.0));
	color *= 0.75 + 1.0 * veil * deep + 0.45 * thread * deep + 0.8 * pow(abs(edge), 3.0);
	color = mix(color, vec3(1.5, 1.25, 0.85) * (0.45 + 0.75 * pow(abs(open), 2.0)) * (0.7 + 0.3 * n.y + 0.5 * pow(abs(edge), 2.0)), dim);
	ALBEDO = color * bright * 0.5;
}
