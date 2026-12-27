shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// The maple of the basketball court with everything painted on it. It takes the place of
// the floor's plain maple, so the floor's baked light lies on wood and paint alike.
//
// `p` is in meters from the middle of the center circle: x across the court, y along it.
// Both halves are alike, so most of it is worked out for one half, from its size alone.

uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D badge : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D name_plate : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 wood_tint : source_color = vec3(1.0, 0.886, 0.706);
uniform vec3 white : source_color = vec3(0.945, 0.925, 0.878);
uniform vec3 orange : source_color = vec3(0.863, 0.29, 0.133);
uniform vec3 ink : source_color = vec3(0.11, 0.169, 0.29);
uniform vec2 middle; // Of the court, in the world.

// The same as in tools/floors/gym_court.py and court_hall.gd.
const float HALF = 4.45;
const float END = 12.8;
const float HOOP = 11.215;
const float FREE = 7.0;
const float KEY = 1.83;
const float THREE = 6.2;
const float CORNER = 3.8;
const float CIRCLE = 1.83;
const float RESTRICTED = 1.22;
const float BOARD = 11.6;
const float BADGE = 1.62;
const float APRON_SIDE = 0.65;
const float APRON_END = 1.25;
const float L = 0.025; // Half the width of a line.

varying vec2 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(floor(cell + vec2(1.0, 0.0) + 0.5)), part.x), mix(hash(floor(cell + vec2(0.0, 1.0) + 0.5)), hash(floor(cell + vec2(1.0, 1.0) + 0.5)), part.x), part.y);
}

// How much of a dot `wide` across lies between two places. It stays right far away,
// where a line is thinner than a dot.
float between(float v, float from, float to, float wide) {
	return clamp((min(v + wide * 0.5, to) - max(v - wide * 0.5, from)) / wide, 0.0, 1.0);
}

float line(float v, float where, float wide) {
	return between(v, where - L, where + L, wide);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0));
	BINORMAL = normalize(vec3(0.0, 0.0, -1.0));
}

void fragment() {
	vec2 p = at - middle;
	vec2 f = max(fwidth(p), vec2(0.0001));
	vec2 a = abs(p);
	float way = p.y < 0.0 ? -1.0 : 1.0;

	// Which way a round line runs decides how wide a dot is across it.
	vec2 from_middle = p;
	vec2 from_free = vec2(p.x, FREE - a.y); // Its y is toward the middle of the court.
	vec2 from_rim = vec2(p.x, HOOP - a.y);
	float r_middle = max(length(from_middle), 0.001);
	float r_free = max(length(from_free), 0.001);
	float r_rim = max(length(from_rim), 0.001);
	float f_middle = max(dot(abs(from_middle) / r_middle, f), 0.0001);
	float f_free = max(dot(abs(from_free) / r_free, f), 0.0001);
	float f_rim = max(dot(abs(from_rim) / r_rim, f), 0.0001);

	// Stain: the keys with their half circles, the ring at the middle and the apron.
	float inside = between(a.x, -1.0, HALF, f.x) * between(a.y, -1.0, END, f.y);
	float keys = max(between(a.x, -1.0, KEY, f.x) * between(a.y, FREE, END, f.y), between(r_free, -1.0, KEY, f_free) * between(a.y, 0.0, FREE, f.y));
	float ring = between(r_middle, -1.0, CIRCLE, f_middle);
	float apron = between(a.x, -1.0, HALF + APRON_SIDE, f.x) * between(a.y, -1.0, END + APRON_END, f.y) * (1.0 - inside);

	// Lines.
	float lines = max(line(a.x, HALF, f.x) * between(a.y, -1.0, END + L, f.y), line(a.y, END, f.y) * between(a.x, -1.0, HALF + L, f.x));
	lines = max(lines, line(p.y, 0.0, f.y) * between(a.x, -1.0, HALF, f.x) * (1.0 - between(r_middle, -1.0, BADGE, f_middle)));
	lines = max(lines, line(r_middle, CIRCLE, f_middle));
	lines = max(lines, line(a.y, FREE, f.y) * between(a.x, -1.0, KEY + L, f.x));
	lines = max(lines, line(a.x, KEY, f.x) * between(a.y, FREE, END, f.y));
	// The free throw circle, whole toward the middle and broken inside the key.
	float turn = atan(from_free.y - 0.0001, from_free.x) / PI * 15.0; // Fifteen pieces to a half: eight dashes and the gaps.
	float dash = (abs(mod(turn - 0.5, 2.0) - 1.0) - 0.5) * PI * KEY / 15.0;
	float whole = from_free.y > 0.0 ? 1.0 : clamp(dash / f_free + 0.5, 0.0, 1.0);
	lines = max(lines, line(r_free, KEY, f_free) * whole);
	// Three points: an arc, and straight lines where the sides leave no room for it.
	float bend = sqrt(THREE * THREE - CORNER * CORNER);
	lines = max(lines, from_rim.y > bend ? line(r_rim, THREE, f_rim) : line(a.x, CORNER, f.x) * between(a.y, -1.0, END, f.y) * step(HOOP - bend, a.y));
	// No charging under the basket.
	lines = max(lines, from_rim.y > 0.0 ? line(r_rim, RESTRICTED, f_rim) : line(a.x, RESTRICTED, f.x) * between(a.y, HOOP, BOARD, f.y));
	// Where the rebounders stand: a block, and three marks up each side of the key.
	float beside = between(a.x, KEY + L, KEY + L + 0.2, f.x);
	float back = END - a.y;
	float marks = between(back, 2.13, 2.43, f.y);
	marks = max(marks, max(line(back, 3.37, f.y), max(line(back, 4.31, f.y), line(back, 5.25, f.y))));
	lines = max(lines, beside * marks);
	// How far each coach may come, from the side.
	lines = max(lines, line(a.y, 4.27, f.y) * between(a.x, HALF - 0.45, HALF, f.x));

	// The club's name, read from inside the court.
	vec2 plate = vec2(0.5 - way * p.x / 4.2, 0.5 - (a.y - END - 0.64) / 0.7);
	float letters = texture(name_plate, plate).r * step(abs(plate.x - 0.5), 0.5) * step(abs(plate.y - 0.5), 0.5);

	// Wear: dull where people run and turn, most of all under the baskets and at the line.
	float broad = noise(p * 1.7) * 0.6 + noise(p * 6.1) * 0.4;
	float near = 1.0 - smoothstep(4.0, 12.0, length(VERTEX));
	float scuffs = smoothstep(0.7, 0.95, noise(p * vec2(38.0, 7.0) + broad * 5.0)) * near;
	float busy = max(exp(-r_rim * r_rim * 0.12), max(exp(-dot(from_free, from_free) * 0.5), exp(-r_middle * r_middle * 0.25) * 0.5)) * inside;
	float worn = clamp(busy * (0.35 + broad * 0.9), 0.0, 1.0);

	vec3 maple = texture(wood, at * 0.6).rgb;
	float grain = clamp(dot(maple, vec3(0.3, 0.59, 0.11)) / 0.225, 0.45, 1.6); // 1 is the wood's own middle.
	maple *= wood_tint;
	vec3 color = mix(maple, orange * mix(0.55, 1.0, grain) * 0.95, keys * (0.93 - worn * 0.18));
	color = mix(color, orange * mix(0.55, 1.0, grain) * 0.95, ring * 0.93);
	color = mix(color, ink * mix(0.6, 1.0, grain), apron * 0.95);
	// The badge stands upright for somebody who comes in at the door, on +x.
	vec3 bird = texture(badge, vec2(0.5 - p.y / (2.0 * BADGE), 0.5 + p.x / (2.0 * BADGE))).rgb;
	color = mix(color, bird * mix(0.85, 1.0, grain), between(r_middle, -1.0, BADGE, f_middle));
	float paint = max(lines, letters);
	color = mix(color, white * mix(0.88, 1.0, grain), paint * (0.97 - worn * 0.22 * smoothstep(0.45, 0.8, broad)));

	ALBEDO = color * (1.0 - scuffs * 0.05);
	NORMAL_MAP = texture(wood_normal, at * 0.6).rgb;
	NORMAL_MAP_DEPTH = 0.3;
	ROUGHNESS = clamp(0.26 + worn * 0.16 + broad * 0.05 + scuffs * 0.1, 0.0, 1.0);
	SPECULAR = 0.5;
}
