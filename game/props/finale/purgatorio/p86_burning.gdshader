shader_type spatial;
// People made of fire. They walk in it, and it does not eat them.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D flames : repeat_disable, filter_linear_mipmap;
uniform float stride = 0.0; // How far the legs swing.
uniform float height = 1.75;
instance uniform float there = 1.0; // 0 is gone.
instance uniform float moment = 0.0;

varying vec3 at;
varying vec3 facing;
varying vec3 own;

float lump(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = fract(sin(vec4(dot(i, vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 0, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(0, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7)))) * 43758.5);
	vec4 b = fract(sin(vec4(dot(i, vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 0, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(0, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7)), dot(floor(i + vec3(1, 1, 0) + 0.5), vec3(12.9, 78.2, 37.7))) + 37.7) * 43758.5);
	vec4 c = mix(a, b, f.z);
	return mix(mix(c.x, c.y, f.x), mix(c.z, c.w, f.x), f.y);
}

void vertex() {
	own = VERTEX;
	// The legs swing from the hip, each against the other, and the cloth between them follows.
	float hip = height * 0.53;
	float down = clamp((hip - VERTEX.y) / hip, 0.0, 1.0);
	float side = clamp(VERTEX.x * 14.0, -1.0, 1.0);
	float step_ = sin(TIME * 3.6 + moment);
	VERTEX.z += stride * down * side * (step_ - 1.0) * 0.45;
	VERTEX.y += stride * down * max(side * cos(TIME * 3.6 + moment), 0.0) * 0.07 + stride * 0.02 * abs(cos(TIME * 3.6 + moment));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.x += sin(at.y * 7.0 - TIME * 7.0 + moment) * 0.012;
	at.z += sin(at.y * 5.0 - TIME * 6.0) * 0.012;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	float edge = 1.0 - abs(dot(n, view));
	float flow = lump(vec3(at.x * 5.0, at.y * 3.0 - TIME * 3.4, at.z * 5.0) + moment) * 0.6 + lump(vec3(at.x * 13.0, at.y * 7.0 - TIME * 6.0, at.z * 13.0)) * 0.4;
	if (flow > there * 1.25 - 0.1 || (edge > 0.86 && flow > 0.62)) {
		discard;
	}
	float open = COLOR.r;
	float hot = 0.12 + 0.55 * pow(abs(edge), 1.7) + 0.42 * flow * open + 0.22 * max(n.y, 0.0) - 0.30 * (1.0 - open);
	vec3 color = vec3(0.9, 0.12, 0.015) * smoothstep(0.0, 0.35, hot) + vec3(1.5, 0.62, 0.10) * smoothstep(0.28, 0.65, hot) + vec3(2.6, 2.0, 1.1) * smoothstep(0.62, 1.05, hot);
	ALBEDO = color * 0.8;
}
