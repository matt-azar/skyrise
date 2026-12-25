// Where the souls of 89 are. Eighteen rings turn over the instrument. Each note calls one of the
// first twelve out of the dance, to lie along the edge of a petal in the great rose, which hangs
// in the air. D89Dance sets these. Their places are in the act's own space.

const int RINGS = 18;
const float TURN = 6.2831853;

uniform vec4 ring_place[18]; // Middle, and radius.
uniform vec4 ring_tilt[18]; // A quaternion.
uniform vec4 ring_state[18]; // How far it has turned, how much of it is in the rose, how it answers a note, its speed.
uniform vec4 ring_color[18]; // And how bright.
uniform vec4 ring_goal[18]; // In the rose: 0 a petal or 1 a circle, the petal's number or the radius, the pitch 0 to 1, leaves.
uniform vec4 ring_answer[18]; // Tightens, lifts, blooms, spins: how much of each while it answers.
uniform vec3 rose_at = vec3(0.0, 17.5, -19.0);
uniform float rose_beat = 0.0;

vec3 turned(vec4 q, vec3 p) {
	return p + 2.0 * cross(q.xyz, cross(q.xyz, p) + q.w * p);
}

// A place in the plane of the rose, which leans a little toward the instrument.
vec3 in_rose(vec2 p) {
	p *= 1.12;
	return rose_at + vec3(p.x, p.y * 0.985, p.y * 0.17);
}

// The edge of a petal. High notes reach farther out, and low ones are broad.
vec2 petal_edge(float number, float pitch, float leaves, float along) {
	float low = 2.35;
	float high = 7.1 + pitch * 1.75;
	float y = 0.5 - 0.5 * cos(along * TURN);
	float x = sin(along * TURN) * mix(1.60, 1.28, pitch) * (0.36 + 0.84 * y);
	x *= 1.0 + 0.055 * cos(y * leaves * TURN);
	y = mix(low, high, y);
	float a = number / 12.0 * TURN;
	return vec2(x * cos(a) + y * sin(a), y * cos(a) - x * sin(a));
}

vec3 soul_at(int ring, float along, float lag, vec3 own) {
	vec4 place = ring_place[ring];
	vec4 state = ring_state[ring];
	vec4 answer = ring_answer[ring] * state.z;
	float a = along * TURN + state.x - lag * sign(state.w);
	float r = place.w * (1.0 + own.x * 0.035);
	r *= 1.0 - 0.34 * answer.x + 0.22 * answer.z * cos(a * 5.0 - state.x * 4.0);
	vec3 p = vec3(cos(a) * r, own.y * 0.22 + 1.1 * answer.w * sin(a * 3.0), sin(a) * r);
	p = place.xyz + turned(ring_tilt[ring], p) + vec3(0.0, 3.0 * answer.y, 0.0);
	float into = smoothstep(0.0, 1.0, clamp(state.y * 1.5 - along * 0.5, 0.0, 1.0));
	if (into > 0.0) {
		vec4 goal = ring_goal[ring];
		float flow = along + state.x * 0.012;
		vec2 to = goal.x < 0.5 ? petal_edge(goal.y, goal.z, goal.w, fract(flow)) : vec2(sin(flow * TURN), cos(flow * TURN)) * goal.y;
		to *= 1.0 + 0.05 * state.z * step(0.99, state.y);
		vec3 end = in_rose(to) + vec3(own.x, own.y, own.z) * 0.05;
		p = mix(p, end, into);
		p += vec3(sin(along * TURN) * 1.6, 2.6, cos(along * TURN) * 1.6) * sin(into * 3.14159);
	}
	return p;
}

float in_place(int ring) { return ring_state[ring].y; }
