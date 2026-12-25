// What all shaders of the Empyrean share: the shape of the rose, the way the river lies, the
// colors of its light, and the window. Places are from the level's own floor, y up.

uniform float ground = 440.0; // The floor's height in the world.
uniform vec4 pane = vec4(0.0); // The window: half its width, its lower and upper edge and its z. No width: it isn't there.
uniform float glory : hint_range(0.0, 1.0) = 1.0; // How much of the rose's light is there. It goes petal by petal.
uniform float opened : hint_range(0.0, 1.0) = 1.0; // How far the rose has opened.
uniform float bend : hint_range(0.0, 1.0) = 1.0; // 0 is a river, 1 a ring.

const vec3 MIDDLE = vec3(0.0, 0.0, 50.0);
const vec3 HEART = vec3(0.0, 34.0, 50.0); // Where the light is once the rings lie over the lake.
const float WHORLS = 8.0;
const vec3 LAPIS = vec3(0.008, 0.018, 0.074);

float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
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
	vec3 color = mix(LAPIS * 1.3, vec3(0.045, 0.085, 0.27), smoothstep(0.0, 0.3, l));
	color = mix(color, vec3(0.30, 0.33, 0.46), smoothstep(0.22, 0.48, l));
	color = mix(color, vec3(0.86, 0.72, 0.55), smoothstep(0.42, 0.7, l));
	color = mix(color, vec3(1.9, 1.72, 1.42), smoothstep(0.64, 0.92, l));
	return mix(color, vec3(4.2, 3.9, 3.4), smoothstep(0.88, 1.15, l));
}

// Light doesn't lie evenly on the rose. Broad beams go round in it slowly, and its depths are dimmer.
float beams(vec3 at) {
	float a = atan(at.x - MIDDLE.x, at.z - MIDDLE.z);
	float high = clamp(at.y / 110.0, 0.0, 1.0);
	float one = 0.5 + 0.5 * sin(a * 3.0 + high * 2.4 - TIME * 0.05);
	float two = 0.5 + 0.5 * sin(a * 7.0 - high * 3.0 + TIME * 0.037 + 1.0);
	return mix(0.76, 1.16, one * 0.68 + two * 0.32) * mix(0.92, 1.1, high);
}

// How much of a petal's own light is left, from 0 to 1. The outer ones go first.
float petal_light(float whorl, float turn) {
	float late = 0.62 * (1.0 - whorl / (WHORLS - 1.0)) + 0.3 * dice(vec2(whorl * 7.0, floor(turn * 53.0)));
	return smoothstep(0.0, 0.08, glory - late * 0.92);
}

// A point of a petal: `u` from -1 to 1 across, `v` from 0 at the root to 1 at the lip.
vec3 petal_at(float whorl, float turn, float many, float u, float v) {
	float t = whorl / (WHORLS - 1.0);
	float seed = dice(vec2(whorl * 3.1, floor(turn * 97.0)));
	float lip_out = mix(57.0, 134.0, pow(abs(t), 0.92));
	float lip_up = mix(13.0, 114.0, pow(abs(t), 1.1)) * (0.975 + 0.05 * seed);
	float root_out = lip_out - mix(5.5, 19.0, t);
	float root_up = lip_up - mix(14.0, 40.0, t);
	// Rises as a bowl, then the lip rolls outward.
	float s = 1.0 - v;
	float out_ = s * s * root_out + 2.0 * s * v * mix(root_out, lip_out, 0.82) + v * v * lip_out;
	float up = s * s * root_up + 2.0 * s * v * mix(root_up, lip_up, 0.4) + v * v * lip_up;
	float roll = smoothstep(0.8, 1.0, v);
	float size = mix(1.0, 2.2, t);
	out_ += roll * roll * 2.2 * size;
	up -= roll * roll * 1.1 * size;
	// Round at the top with a small notch, its sides drawn in, its right edge before the next petal.
	float across = sqrt(max(1.0 - pow(abs(v), 5.0) * 0.93, 0.0)) * mix(0.8, 1.0, smoothstep(0.0, 0.5, v));
	up -= pow(abs(u), 2.8) * v * v * 6.0 * size - exp(-u * u * 14.0) * v * v * 0.7 * size; // Every petal shows its own arch.
	out_ += (-u * 1.5 - u * u * 3.4 + 1.4) * size * v; // Hollow like a hand.
	out_ += sin(u * 5.0 + seed * 40.0) * 0.3 * size * v * v;
	up += sin(u * 7.0 + seed * 60.0) * 0.22 * size * v * v;
	float wide = 3.14159 / many * 1.42;
	float a = turn + u * across * wide;
	// Shut, it stands close round the lake, below its shore.
	float mine = smoothstep(0.0, 1.0, clamp(opened * 2.1 - t * 1.1, 0.0, 1.0));
	out_ = mix(52.0 + t * 4.0 + v * 2.0, out_, mine);
	up = mix(-12.0 + v * 6.0, up, mine * mine * (3.0 - 2.0 * mine));
	return MIDDLE + vec3(sin(a) * out_, up, -cos(a) * out_);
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
