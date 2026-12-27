shader_type spatial;
// What is seen in an open doorway of the Inferno: a stair cut in the rock. The level's own light
// reaches the first steps, and the rest is dark, with a little smoke.
render_mode unshaded;
#include "res://game/finale/finale_grain.gdshaderinc"
#include "res://game/finale/gate_stair.gdshaderinc"

global uniform vec4 finale_sky;
global uniform vec4 finale_ground;

uniform float up = -1.0; // 1 for a stair that goes up.
uniform vec3 stone : source_color = vec3(0.42, 0.39, 0.37);

varying vec3 place;
varying vec3 eye;

float grain(vec2 p) {
	return fract(sin(dot(floor(p + 0.5), vec2(127.1, 311.7))) * 43758.55);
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
	float deep = max(-met.at.z, 0.0);
	vec2 on = abs(met.normal.x) > 0.5 ? met.at.zy : abs(met.normal.y) > 0.5 ? met.at.xz : met.at.xy;
	float rough = 0.55 + 0.5 * cloud(on * vec2(3.0, 5.0)) + 0.3 * cloud(on * 15.0);
	// Light comes in at the door, so it falls on what faces it.
	float falls = met.normal.z > 0.5 ? 1.0 : met.normal.y > 0.5 ? 0.75 : met.normal.y < -0.5 ? 0.3 : 0.5;
	falls *= exp(-deep * 0.6) * met.edge;
	vec3 light = finale_sky.rgb + finale_ground.rgb;
	float smoke = cloud(vec2(place.x * 2.2 + met.at.x, place.y * 1.6 - TIME * 0.12)) * cloud(vec2(place.x * 4.5 - TIME * 0.05, place.y * 3.0 - TIME * 0.2));
	ALBEDO = light * (stone * rough * falls * 1.5 + smoke * 0.05 * (1.0 - exp(-deep * 0.6)));
}
