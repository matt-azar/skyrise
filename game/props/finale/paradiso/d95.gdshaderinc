// What all shaders of the Empyrean share: the shape of the rose, the way the river lies, the
// colors of its light, and the window. Places are from the level's own floor, y up.
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float ground = 440.0; // The floor's height in the world.
uniform vec4 pane = vec4(0.0); // The window: half its width, its lower and upper edge and its z. No width: it isn't there.
uniform float glory : hint_range(0.0, 1.0) = 1.0; // How much of the rose's light is there. It goes petal by petal.
uniform float opened : hint_range(0.0, 1.0) = 1.0; // How far the rose has opened.
uniform float bend : hint_range(0.0, 1.0) = 1.0; // 0 is a river, 1 a ring.

const vec3 MIDDLE = vec3(0.0, 0.0, 50.0);
const vec3 HEART = vec3(0.0, 34.0, 50.0); // Where the light is once the rings lie over the lake.
const vec3 LAPIS = vec3(0.008, 0.018, 0.074);
const float ROUND = 15.5; // Petals in one turn of the spiral. As in D95Rose.
const float TURNS = 5.0;
const float TAU_ = 6.2831853;

float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(floor(i + vec2(1, 0) + 0.5)), f.x), mix(dice(floor(i + vec2(0, 1) + 0.5)), dice(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// Whether something is seen through the window. Then the real city is there instead.
bool is_through(vec3 at, vec3 eye) {
	if (pane.x <= 0.0 || eye.z >= pane.w || at.z <= pane.w) {
		return false;
	}
	vec3 hit = mix(eye, at, (pane.w - eye.z) / (at.z - eye.z));
	return abs(hit.x) < pane.x && hit.y > pane.y && hit.y < pane.z;
}

// From lapis shadow over blue dusk and ivory to white that is brighter than the screen.
vec3 heaven(float l) {
	vec3 color = mix(LAPIS * 1.3, vec3(0.035, 0.075, 0.3), smoothstep(0.0, 0.3, l));
	color = mix(color, vec3(0.26, 0.31, 0.56), smoothstep(0.22, 0.46, l));
	color = mix(color, vec3(0.78, 0.58, 0.38), smoothstep(0.42, 0.68, l));
	color = mix(color, vec3(1.3, 1.12, 0.86), smoothstep(0.64, 0.92, l));
	return mix(color, vec3(3.2, 2.9, 2.4), smoothstep(0.88, 1.15, l));
}

// The petals stand on one spiral that widens as it climbs. `w` counts its turns, from -0.5 to TURNS.
float lip_out_at(float w) {
	return 61.0 * pow(1.19, w);
}

float lip_up_at(float w) {
	return 13.0 + 60.33 * (pow(1.22, w) - 1.0);
}

float turns_at(float up) {
	return log(max(1.0 + (up - 13.0) / 60.33, 0.2)) / log(1.22);
}

// How much of a petal's own light is left, from 0 to 1. The outer ones go first, one after another.
float petal_light(float w) {
	float late = 0.72 * (1.0 - w / (TURNS + 0.2)) + 0.05 * dice(vec2(floor(w * ROUND + 0.5), 7.0));
	return smoothstep(0.0, 0.16, glory - late);
}

// Whether a petal is open far enough for those who sit on it.
float seated(float w) {
	return smoothstep(0.55, 0.95, clamp(opened * 2.3 - 1.3 * w / TURNS, 0.0, 1.0));
}

// How high on its petal a place is once the round top is counted in.
float height_on(float u, float v) {
	float side = abs(u);
	return v * (1.0 - 0.40 * pow(abs(side), 2.3) + 0.035 * exp(-side * side * 22.0));
}

// A point of a petal: `u` from -1 to 1 across, `v` from 0 at the root to 1 at the lip.
vec3 petal_at(float w, float turn, float u, float v) {
	float seed = dice(vec2(floor(w * ROUND + 0.5), 3.0));
	float lip_out = lip_out_at(w);
	float lip_up = lip_up_at(w) * (0.96 + 0.08 * seed);
	float tall = 29.0 * pow(1.22, w);
	float h = height_on(u, v);
	float s = 1.0 - h;
	float out_ = lip_out + tall * (-0.52 * s * s - 0.30 * s * h);
	float up = lip_up - tall * (s * s + 0.86 * s * h);
	// Hollow like a hand, one side before the next petal, and curled outward all along its thin edge.
	float curl = smoothstep(0.8, 1.0, v);
	float side_curl = smoothstep(0.76, 1.0, abs(u)) * smoothstep(0.25, 0.6, v);
	float ruffle = sin(u * 4.6 + seed * 40.0) * 0.5 + sin(u * 9.0 + seed * 71.0) * 0.28;
	out_ += tall * (-0.075 * u * u * v + 0.05 * u);
	out_ += tall * (0.15 * curl * curl + 0.07 * side_curl * side_curl) * (1.0 + 0.3 * ruffle);
	up -= tall * (0.055 * curl * curl * curl);
	up += tall * 0.012 * ruffle * v * v;
	float a = turn + u * mix(0.70, 1.0, smoothstep(0.0, 0.55, v)) * 0.32;
	// Shut, it is a bud that lies round the lake below its shore. It unwinds as it opens.
	float mine = smoothstep(0.0, 1.0, clamp(opened * 2.3 - 1.3 * w / TURNS, 0.0, 1.0));
	float rises = mine * (2.0 - mine);
	out_ = mix(50.0 + v * 3.0 + w * 0.6, out_, mine * mine * (3.0 - 2.0 * mine));
	up = mix(-8.0 - tall * 0.15 * s, up, rises);
	a -= (1.0 - mine) * 0.9;
	return MIDDLE + vec3(sin(a) * out_, up, -cos(a) * out_);
}

int rows_of(float w) {
	return int(5.0 + w * 1.2);
}

// Light doesn't lie evenly on the rose. Broad beams go round in it slowly.
float beams(vec3 at) {
	float a = atan(at.x - MIDDLE.x, at.z - MIDDLE.z);
	float high = clamp(at.y / 110.0, 0.0, 1.0);
	return 0.5 + 0.34 * sin(a * 3.0 + high * 2.4 - TIME * 0.05) + 0.16 * sin(a * 7.0 - high * 3.0 + TIME * 0.037 + 1.0);
}

// How far a place has gone over into the light that is behind everything.
float dissolved(float w, float far) {
	return 0.86 * smoothstep(2.3, 5.4, w + 0.004 * (far - 60.0));
}

const vec3 BEYOND = vec3(1.25, 0.99, 0.64); // That light.

// The color of a petal at a height on it (see height_on). `turned` is how much it faces the heart, `edge` how
// thin it is there, from 0 to 1. Its depth is lapis, its face is warm and white, and the thin edge lets light through.
vec3 petal_color(float w, float u, float h, float turned, float edge, float beam, float far) {
	float clear = smoothstep(0.26, 0.60, h + 0.10 * u); // Out of the depth behind the petals before it.
	float face = (0.52 + 0.48 * turned) * mix(0.8, 1.14, beam);
	vec3 ivory = mix(vec3(0.34, 0.215, 0.15), vec3(1.12, 0.94, 0.70), clamp(face * 1.15 - 0.22 + 0.24 * h, 0.0, 1.0));
	// Gold at the heart of the flower, and low in every petal.
	ivory *= mix(vec3(1.22, 0.86, 0.42), vec3(1.0), smoothstep(-0.2, 2.1, w + 1.2 * h - 0.5));
	vec3 shade = mix(vec3(0.012, 0.028, 0.13), vec3(0.045, 0.08, 0.31), smoothstep(0.02, 0.5, h));
	vec3 color = mix(shade, ivory, clear * mix(0.12, 1.0, smoothstep(-0.9, -0.3, u)));
	color += vec3(0.5, 0.25, 0.07) * clear * (1.0 - smoothstep(0.45, 0.8, h)) * 0.5;
	// Light passes through where it is thin.
	color += vec3(0.80, 0.52, 0.30) * edge * mix(0.3, 1.0, smoothstep(-0.6, 0.2, u)) * (0.45 + 0.55 * beam) + vec3(0.16, 0.10, 0.05) * smoothstep(0.55, 1.0, h);
	return mix(color, BEYOND, dissolved(w, far));
}

// The middle of the river of light at `s` (0 to 1) and, once it is bent round, of the ring it makes.
vec3 river_at(float s) {
	vec3 fall = vec3(24.0 * sin(s * 5.2 + 0.4) * (1.0 - s * 0.25), 74.0 * pow(abs(1.0 - s), 1.6), mix(-62.0, 47.0, s));
	float a = (s - 0.5) * 6.28318;
	vec3 ring = MIDDLE + vec3(sin(a) * 43.6, 0.0, -cos(a) * 43.6);
	float mine = smoothstep(0.0, 1.0, clamp(bend * 1.8 - (1.0 - s) * 0.8, 0.0, 1.0));
	vec3 at = mix(fall, ring, mine);
	at.y += sin(mine * 3.14159) * 3.0;
	return at;
}

vec3 river_side(float s) {
	vec3 way = river_at(s + 0.004) - river_at(s - 0.004);
	return normalize(vec3(-way.z, 0.0, way.x) + vec3(0.0001, 0.0, 0.0));
}
