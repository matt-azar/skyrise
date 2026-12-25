shader_type spatial;
// A white silk ribbon with a gold thread along each edge. UV.y runs along it.
render_mode cull_disabled, unshaded;
#include "res://game/finale/finale_light.gdshaderinc"

uniform float wave = 0.1;
uniform float long = 1.5;

varying vec3 at;
varying vec3 facing;

vec3 bend(float s, float side) {
	float t = TIME * 1.1;
	float free = smoothstep(0.0, 0.5, s);
	vec3 way = vec3(sin(s * 7.0 - t * 1.7) * wave, 0.0, cos(s * 5.0 - t * 1.3) * wave) * free;
	float turn = s * 4.0 + sin(t * 0.7 + s * 3.0) * 0.8;
	return vec3(0.0, s * long, 0.0) + way + vec3(cos(turn), 0.0, sin(turn)) * side;
}

void vertex() {
	float side = VERTEX.x;
	vec3 here = bend(UV.y, side);
	vec3 along = bend(UV.y + 0.01, side) - here;
	vec3 aside = bend(UV.y, side + 0.01) - here;
	VERTEX = here;
	NORMAL = normalize(cross(along, aside) + vec3(1e-12));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	n *= sign(dot(n, view));
	float hem = smoothstep(0.36, 0.38, abs(UV.x - 0.5)) * smoothstep(0.46, 0.44, abs(UV.x - 0.5));
	vec3 silk = mix(vec3(0.95, 0.94, 0.91), vec3(0.85, 0.5, 0.14), hem);
	vec3 light = finale_light(at, n, 1.0, vec2(1.0), 0.6);
	float gloss = pow(max(dot(n, normalize(view + vec3(0.0, 1.0, 0.0))), 0.0), 8.0) * 0.25;
	ALBEDO = silk * (light + gloss) * 0.95;
}
