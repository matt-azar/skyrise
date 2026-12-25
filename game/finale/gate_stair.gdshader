shader_type spatial;
// What is seen in an open doorway of Purgatorio: a stair cut in the marble, and warm light that comes down it.
// The stair is not built. Each point follows the look into it, as far as a tread, a riser, a wall or the vault.
render_mode unshaded;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float up = 1.0; // -1 for a stair that goes down.
uniform vec3 stone : source_color = vec3(0.90, 0.86, 0.80);
uniform vec3 light : source_color = vec3(1.0, 0.85, 0.62);
uniform float bright = 1.7;

const float HALF = 0.70;
const float TALL = 2.4;
const float TREAD = 0.32;
const float RISE = 0.19;
const int STEPS = 18;

varying vec3 place;
varying vec3 eye;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(p), grain(p + vec2(1, 0)), f.x), mix(grain(p + vec2(0, 1)), grain(p + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	place = VERTEX + vec3(0.0, TALL * 0.5, 0.0);
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz + vec3(0.0, TALL * 0.5, 0.0);
}

void fragment() {
	vec3 way = normalize(place - eye);
	way.z = min(way.z, -0.02);
	float end = 60.0;
	vec3 normal = vec3(0.0);
	// The walls.
	if (abs(way.x) > 0.0001) {
		float t = (sign(way.x) * HALF - place.x) / way.x;
		if (t > 0.0 && t < end) {
			end = t;
			normal = vec3(-sign(way.x), 0.0, 0.0);
		}
	}
	// The vault, which goes along with the stair.
	float slope = up * RISE / TREAD;
	float climb = way.y + way.z * slope;
	if (climb > 0.0001) {
		float round_ = 0.30 * (1.0 - pow(abs(place.x / HALF), 2.0));
		float t = max(TALL + round_ - place.y, 0.0) / climb;
		if (t < end) {
			end = t;
			normal = vec3(-place.x * 0.8, -1.0, 0.0);
		}
	}
	float edge = 1.0;
	for (int i = 0; i < STEPS; i++) {
		float from = float(i) * TREAD;
		float high = up > 0.0 ? float(i + 1) * RISE : -float(i) * RISE;
		if (up > 0.0) {
			float t = -from / way.z;
			float y = place.y + way.y * t;
			if (t < end && y <= high && y > high - RISE - 0.01) {
				end = t;
				normal = vec3(0.0, 0.0, 1.0);
				edge = mix(0.55, 1.0, smoothstep(0.0, 0.06, y - high + RISE)) + 0.25 * smoothstep(0.025, 0.0, high - y);
				break;
			}
		}
		if (way.y < 0.0) {
			float t = (high - place.y) / way.y;
			float z = -(way.z * t);
			if (t > 0.0 && t < end && z >= from && z <= from + TREAD) {
				end = t;
				normal = vec3(0.0, 1.0, 0.0);
				edge = mix(1.1, 0.72, smoothstep(0.0, TREAD, z - from));
				break;
			}
		}
	}
	vec3 at = place + way * end;
	float deep = -at.z;
	float far = 1.0 - exp(-deep * 0.34);
	vec2 on = abs(normal.x) > 0.5 ? at.zy : abs(normal.y) > 0.5 ? at.xz : at.xy;
	float marble = 0.82 + 0.25 * cloud(on * vec2(3.0, 5.0)) + 0.10 * cloud(on * 17.0);
	marble *= 1.0 - 0.35 * smoothstep(0.05, 0.0, abs(cloud(on * 2.3 + 4.0) - 0.5));
	// Courses in the walls.
	if (abs(normal.x) > 0.5) {
		float course = at.y - deep * slope;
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
