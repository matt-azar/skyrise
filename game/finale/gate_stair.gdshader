shader_type spatial;
// What is seen in an open doorway of Purgatorio: a stair cut in the marble, and warm light that comes down it.
render_mode unshaded;
#include "res://game/finale/finale_grain.gdshaderinc"
#include "res://game/finale/gate_stair.gdshaderinc"

uniform float up = 1.0; // -1 for a stair that goes down.
uniform vec3 stone : source_color = vec3(0.90, 0.86, 0.80);
uniform vec3 light : source_color = vec3(1.0, 0.85, 0.62);
uniform float bright = 1.7;

varying vec3 place;
varying vec3 eye;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	place = VERTEX + vec3(0.0, TALL * 0.5, 0.0);
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz + vec3(0.0, TALL * 0.5, 0.0);
}

void fragment() {
	Met met = stair_met(place, eye, up);
	vec3 at = met.at;
	vec3 normal = met.normal;
	float edge = met.edge;
	float deep = -at.z;
	float far = 1.0 - exp(-deep * 0.34);
	vec2 on = abs(normal.x) > 0.5 ? at.zy : abs(normal.y) > 0.5 ? at.xz : at.xy;
	float marble = 0.82 + 0.25 * cloud(on * vec2(3.0, 5.0)) + 0.10 * cloud(on * 17.0);
	marble *= 1.0 - 0.35 * smoothstep(0.05, 0.0, abs(cloud(on * 2.3 + 4.0) - 0.5));
	// Courses in the walls.
	if (abs(normal.x) > 0.5) {
		float course = at.y - deep * up * RISE / TREAD;
		marble *= 1.0 - 0.35 * smoothstep(0.018, 0.0, abs(fract(course / 0.42) - 0.5) * 0.42);
		marble *= mix(0.62, 1.0, smoothstep(0.0, 0.30, course));
	}
	// The light comes down the stair, so what faces its end is brighter the nearer it is.
	float falls = 0.30 + 0.90 * far * far;
	falls *= normal.y > 0.5 ? 1.15 : normal.z > 0.5 ? 0.58 : normal.y < -0.5 ? 0.55 : 0.80;
	vec3 color = stone * mix(vec3(1.0, 0.86, 0.72), light * 1.25, far) * marble * edge * falls;
	// The air in it glows, with motes and slow beams.
	float beam = 0.75 + 0.25 * cloud(vec2(at.x * 3.0 + place.x * 2.0, TIME * 0.12 + place.y * 0.7));
	color = mix(color, light * (1.45 * beam), 1.0 - exp(-max(deep - 0.4, 0.0) * 0.13));
	vec2 speck = place.xy * 13.0 + vec2(sin(TIME * 0.2) * 0.6, -TIME * 0.35);
	float mote = smoothstep(0.10, 0.0, length(fract(speck) - 0.5)) * step(0.93, grain(speck));
	color += light * mote * 0.5;
	vec2 door = abs(vec2(place.x / HALF, 0.0));
	color *= mix(1.0, 0.65, smoothstep(0.75, 1.05, door.x) * exp(-deep));
	ALBEDO = color * bright * (up > 0.0 ? 1.0 : 0.62);
}
