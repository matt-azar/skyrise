shader_type spatial;
// Doves that go round together. Custom data: how far round, how fast, how high, and how wide the ring is.
render_mode cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 middle = vec3(8.0, 6.0, -26.0);
uniform float gone = 0.0; // From 0, at the start of their flight, on.
varying vec3 facing;
varying vec3 at;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float a = c.x * 1.3 + TIME * 0.22 * (0.9 + 0.2 * c.y);
	float ring = 9.0 + 16.0 * c.w + 3.0 * sin(TIME * 0.13 + c.x * 5.0);
	vec3 there = middle + vec3(cos(a) * ring, c.z * 7.0 + 2.2 * sin(TIME * 0.31 + c.x * 7.0), sin(a) * ring * 0.8);
	vec3 ahead = normalize(vec3(-sin(a), 0.12 * cos(TIME * 0.31 + c.x * 7.0), cos(a) * 0.8));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ahead) + vec3(1e-12));
	float bank = 0.35;
	vec3 up = normalize(cross(ahead, side) + vec3(1e-12));
	side = normalize(side * cos(bank) + up * sin(bank));
	up = normalize(cross(ahead, side) + vec3(1e-12));
	float rests = smoothstep(0.2, 0.7, sin(TIME * 0.5 + c.x * 11.0));
	float beat = mix(sin(TIME * 13.0 + c.x * 40.0) * 0.9, 0.25, rests);
	float out_ = abs(VERTEX.x);
	vec3 p = VERTEX;
	p.y += out_ * beat;
	p.x *= 1.0 - 0.25 * abs(beat);
	at = there + side * p.x + up * p.y + ahead * p.z;
	facing = normalize(up - side * sign(VERTEX.x) * beat * step(0.02, out_));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(facing);
	n = dot(n, CAMERA_POSITION_WORLD - at) < 0.0 ? -n : n;
	vec3 color = vec3(0.92, 0.91, 0.90) * COLOR.r;
	ALBEDO = color;
	EMISSION = color * (finale_light(at, n, 1.0, vec2(1.0, 0.0), 0.3) + finale_key_a_color.rgb * 0.18);
	ROUGHNESS = 0.8;
}
