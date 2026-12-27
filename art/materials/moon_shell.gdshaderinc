// What the inside of the moon base shares: which room a point is in, seams that meet the
// corners of that room, and pressed panels. The rooms are laid out in tools/floors/moon_base.py.

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable; // orange peel, clouds, scuffs, streaks
uniform sampler2D wear : filter_linear_mipmap, repeat_disable; // worn by feet, dust
uniform float lift = 276.0; // The floor's height in the world.
varying vec3 at;
varying vec3 way;

const int SUIT = 0;
const int AIRLOCK = 1;
const int TUBE = 2;
const int LAB = 3;
const int GALLEY = 4;
const int BUNKS = 5;
const int CONTROL = 6;
const int WORKS = 7;
const int DOME = 8;
const int OUTSIDE = 9;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y -= at.y > lift * 0.5 ? lift : 0.0; // A bake and a picture of one prop have it at the ground.
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

int room_at(vec2 p) {
	if (abs(p.x) < 6.0) {
		if (p.y > 7.0) {
			return abs(p.x) < 1.7 && p.y < 10.5 ? AIRLOCK : OUTSIDE;
		}
		return p.y > 1.3 ? SUIT : (p.y > -4.0 ? TUBE : (p.y > -12.0 ? LAB : OUTSIDE));
	}
	if (abs(p.x) > 18.0 || p.y > 7.0 || p.y < -11.0) {
		return OUTSIDE;
	}
	if (p.x < 0.0) {
		return p.y > -1.0 ? GALLEY : BUNKS;
	}
	return p.y > -1.0 ? CONTROL : (p.x < 12.0 ? WORKS : DOME);
}

// x0, z0, x1, z1
vec4 rect_of(int room, float x) {
	switch (room) {
		case SUIT: return vec4(-6.0, 1.3, 6.0, 7.0);
		case AIRLOCK: return vec4(-1.7, 7.0, 1.7, 10.5);
		case TUBE: return x < 0.0 ? vec4(-6.0, -4.0, -4.0, 1.3) : vec4(4.0, -4.0, 6.0, 1.3);
		case LAB: return vec4(-6.0, -12.0, 6.0, -4.0);
		case GALLEY: return vec4(-18.0, -1.0, -6.0, 7.0);
		case BUNKS: return vec4(-18.0, -11.0, -6.0, -1.0);
		case CONTROL: return vec4(6.0, -1.0, 18.0, 7.0);
		case WORKS: return vec4(6.0, -11.0, 12.0, -1.0);
		case DOME: return vec4(12.0, -11.0, 18.0, -1.0);
	}
	return vec4(-18.0, -12.0, 18.0, 12.0);
}

// Splits a length into whole panels of about `wish`. Gives where in its panel a point is, from
// the panel's middle, the panel's width and its number.
vec3 share(float p, float from, float to, float wish) {
	float wide = (to - from) / max(round((to - from) / wish), 1.0);
	float number = floor((p - from) / wide);
	return vec3(p - from - (number + 0.5) * wide, wide, number);
}

float chance(vec2 cell) {
	return fract(sin(dot(floor(cell + 0.5), vec2(12.9898, 78.233))) * 43758.5453);
}

// A line of half a width around d = 0, as wide as a dot at least but then fainter.
float line(float d, float half_width, float dot_size) {
	return clamp((half_width - abs(d)) / dot_size + 0.5, 0.0, 1.0) * min(1.0, 2.0 * half_width / dot_size);
}

// The distance to the edge of a rounded panel, less than none inside. `out_way` leads to the edge.
float edge_of(vec2 p, vec2 size, float corner, out vec2 out_way) {
	vec2 q = abs(p) - size * 0.5 + corner;
	vec2 side = vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
	if (q.x > 0.0 && q.y > 0.0) {
		float far = max(length(q), 0.0001);
		out_way = q / far * side;
		return far - corner;
	}
	out_way = q.x > q.y ? vec2(side.x, 0.0) : vec2(0.0, side.y);
	return max(q.x, q.y) - corner;
}

// A sheet of metal with its edges turned in and a bead pressed along them. Adds to the slope,
// and gives how dark the seam is.
float pressed(vec2 p, vec2 size, float bead_in, float dot_size, inout vec2 slope) {
	vec2 out_way;
	float d = edge_of(p, size, 0.025, out_way);
	float turned = smoothstep(-0.009, -0.002, d) * clamp(0.012 / dot_size, 0.0, 1.0);
	float b = clamp((d + bead_in) / 0.011, -1.0, 1.0);
	float bead = sin(b * PI) * clamp(0.016 / dot_size, 0.0, 1.0);
	slope += out_way * (-turned * 0.9 - bead * 0.42);
	return max(smoothstep(-0.0035 - dot_size * 0.5, -0.0015 + dot_size * 0.5, d) * min(1.0, 0.006 / dot_size), 0.0);
}

// Screws in a row beside both upright edges of a panel. Gives how much of a screw is here.
float screws(vec2 p, vec2 size, float in_from_edge, float apart, float dot_size, inout vec2 slope, out float slot) {
	slot = 0.0;
	if (dot_size > 0.006) {
		return 0.0;
	}
	float rows = max(round((size.y - 0.06) / apart), 1.0);
	float gap = (size.y - 0.06) / rows;
	float row = clamp(round((p.y + size.y * 0.5 - 0.03) / gap), 0.0, rows);
	vec2 q = vec2(abs(p.x) - size.x * 0.5 + in_from_edge, p.y + size.y * 0.5 - 0.03 - row * gap);
	float d = length(q);
	float here = clamp((0.006 - d) / max(dot_size, 0.0004) + 0.5, 0.0, 1.0) * clamp(2.0 - dot_size / 0.003, 0.0, 1.0);
	q.x *= p.x < 0.0 ? -1.0 : 1.0;
	slope += q / 0.006 * 0.7 * here * step(0.0035, d);
	float turn = chance(vec2(row, p.x < 0.0 ? 1.0 : 2.0)) * PI;
	slot = line(dot(q, vec2(sin(turn), cos(turn))), 0.0007, dot_size) * step(d, 0.005) * here;
	return here;
}

vec2 plan_uv(vec2 p) {
	return (p - vec2(-18.3, -12.3)) / vec2(36.6, 23.1);
}

vec3 to_eye(vec3 world, mat4 view) {
	return normalize((view * vec4(world, 0.0)).xyz);
}
