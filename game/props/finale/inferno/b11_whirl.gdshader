shader_type spatial;
// Souls and leaves that go round and round in the shaft. The custom data of each has how far
// from the middle it flies, how high, how fast and where on the way round it began.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 color : source_color = vec3(0.6);
uniform float flutter = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	vec4 way = INSTANCE_CUSTOM;
	float turn = way.w * TAU + TIME * way.z;
	float wave = sin(TIME * way.z * 1.7 + way.w * 40.0);
	mat3 lean = mat3(MODEL_MATRIX);
	vec3 p = VERTEX;
	if (flutter > 0.0) {
		float spin = TIME * (3.0 + way.z * 9.0) + way.w * 50.0;
		p = mat3(vec3(cos(spin), sin(spin), 0.0), vec3(-sin(spin), cos(spin), 0.0), vec3(0.0, 0.0, 1.0)) * p;
	}
	p = lean * p;
	vec3 n = lean * NORMAL;
	// They face along the way they fly.
	float c = cos(-turn);
	float s = sin(-turn);
	mat3 heading = mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
	p = heading * p;
	facing = normalize(heading * n);
	float out_ = way.x + wave * 0.8;
	vec3 middle = vec3(cos(turn) * out_, way.y + wave * 1.4, sin(turn) * out_);
	at = MODEL_MATRIX[3].xyz + middle + p;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = facing;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 light = finale_light(at, n, COLOR.r, vec2(1.0), 0.25);
	float edge = pow(1.0 - abs(dot(n, normalize(CAMERA_POSITION_WORLD - at))), 3.0);
	ALBEDO = color * COLOR.r;
	ROUGHNESS = 0.8;
	EMISSION = color * COLOR.r * light + finale_key_a_color.rgb * color * edge * 0.35 * COLOR.r;
}
