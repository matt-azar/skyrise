// The mirror maze, worked out for each dot on the screen. Panes stand on the lines of
// a grid of triangles, so a ray of light can be followed from line to line, off as many
// mirrors as it meets. Nothing has to be drawn twice, and nobody is ever in it.
//
// The grid's lines run three ways. Way 0 lies along z, and `across` between lines.
// Points where they meet have a post. See tools/floors/pier_fun_house.py for the plan.
uniform sampler2D boards : source_color, repeat_enable, filter_linear_mipmap;
uniform float across = 1.4; // Between two lines, in metres.
uniform int upright[35]; // Panes on lines along z: 5 lines of 7.
uniform int slanted[48]; // The others: 4 columns of 12.
uniform float power = 1.0;

const int OPEN = 0;
const int MIRROR = 1;
const int GLASS_PANE = 2;
const int WAY_OUT = 3;
const float TOP = 2.6;
const float BEAM = 2.3; // Above this, boards run along every line.
const float KICK = 0.09;
const float POST = 0.05;
const float ROOT3 = 1.7320508;

varying vec3 place;
varying flat vec3 eye;

vec2 normal_of(int way) {
	return way == 0 ? vec2(1.0, 0.0) : (way == 1 ? vec2(-0.5, ROOT3 / 2.0) : vec2(0.5, ROOT3 / 2.0));
}

vec3 lines_at(vec2 p) {
	return vec3(p.x, dot(p, normal_of(1)), dot(p, normal_of(2))) / across + vec3(0.0, 0.5, 0.5);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.55);
}

float soft(vec2 p) {
	vec2 c = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(c), hash(floor(c + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(c + vec2(0, 1) + 0.5)), hash(floor(c + vec2(1, 1) + 0.5)), f.x), f.y);
}

// Light from the lamps on the posts: brightest beside them.
vec3 light_at(vec3 p) {
	vec3 q = lines_at(p.xz) * TAU;
	float near = (cos(q.x) + cos(q.y) + cos(q.z)) / 3.0; // 1 at a post, -0.5 between them
	float patchy = 0.55 + 0.9 * soft(p.xz * 0.42 + 7.0);
	return vec3(1.0, 0.74, 0.46) * (0.34 + 0.3 * max(near, 0.0) * mix(0.6, 1.4, p.y / TOP)) * patchy * power;
}

float detail(float far) {
	return clamp(log2(max(far, 0.4)) + 1.2, 0.0, 6.0);
}

vec3 floor_color(vec3 p, float far) {
	vec3 wood = textureLod(boards, p.xz * 0.45, detail(far)).rgb;
	vec3 cells = floor(lines_at(p.xz));
	bool odd = mod(cells.x + cells.y + cells.z, 2.0) < 0.5;
	vec3 paint = odd ? vec3(0.62, 0.52, 0.36) : vec3(0.07, 0.17, 0.17);
	float gone = smoothstep(0.42, 0.75, soft(p.xz * 3.1) * 0.6 + soft(p.xz * 11.0) * 0.4 + (wood.r - 0.2) * 0.6);
	return mix(paint * (0.4 + wood * 2.2), wood * 0.55, gone * 0.75) * light_at(p);
}

vec3 board_color(vec3 p, float along, float far) {
	vec3 wood = textureLod(boards, vec2(p.y * 0.5 + 0.13, along * 0.5), detail(far)).rgb;
	vec3 paint = p.y > BEAM - 0.001 ? vec3(0.42, 0.1, 0.07) : vec3(0.1, 0.05, 0.04);
	float line = smoothstep(0.006, 0.0, abs(p.y - BEAM - 0.03)) + smoothstep(0.006, 0.0, abs(p.y - BEAM - 0.27));
	return mix(paint, vec3(0.6, 0.45, 0.18), clamp(line, 0.0, 1.0)) * (0.35 + wood * 2.0) * light_at(p);
}

// A post: a barber's pole, with a lamp under its cap.
vec3 post_color(vec3 p, vec2 middle, vec2 out_, vec3 rd) {
	float turn = atan(out_.y, out_.x) / TAU;
	float luck = hash(floor(middle / vec2(across, across / ROOT3) + 0.5));
	if (p.y > 2.1 && p.y < 2.24) {
		float rim = clamp(-dot(out_, normalize(rd.xz)), 0.0, 1.0);
		return luck < 0.2 ? vec3(0.05, 0.04, 0.03) : vec3(1.0, 0.66, 0.3) * mix(0.9, 2.6, rim) * power;
	}
	float side = 0.55 + 0.45 * out_.x * out_.y;
	if (p.y > 2.07 && p.y < 2.27 || p.y < 0.14) {
		return vec3(0.4, 0.27, 0.11) * light_at(p) * (side + 0.5);
	}
	vec3 paint = fract(p.y * 1.7 - turn) < 0.5 ? vec3(0.55, 0.46, 0.32) : vec3(0.36, 0.09, 0.06);
	float gone = smoothstep(0.55, 0.62, soft(vec2(turn * 9.0, p.y * 7.0) + middle * 9.0));
	return mix(paint, vec3(0.12, 0.08, 0.05), gone) * light_at(p) * (side + 0.5);
}

// Fingermarks, damp in the corners and dead silver on an old pane.
float dust_on(vec3 p, float along, float which) {
	float edge = min(min(along, 1.0 - along) * across * 1.15, min(p.y - KICK, BEAM - p.y));
	vec2 at = vec2(along * across * 1.15, p.y) + which * 17.0;
	float grain = soft(at * 7.0) * 0.35 + soft(at * 23.0) * 0.35 + soft(at * 71.0) * 0.3;
	float spots = smoothstep(0.6, 0.95, grain + 0.3 * exp(-edge * 8.0));
	float smear = smoothstep(0.5, 0.9, soft(at * vec2(2.2, 4.5))) * smoothstep(0.75, 0.0, abs(p.y - 1.1));
	return clamp(spots * 0.8 + smear * 0.08 + 0.4 * exp(-edge * 28.0) + 0.02, 0.0, 0.9);
}

vec3 dust_color(vec3 p) {
	return vec3(0.13, 0.105, 0.075) * light_at(p);
}

// No old pane is quite flat or quite straight.
vec3 bent(vec2 n, vec3 p, float which) {
	vec2 at = p.xz * 2.1 + p.y * vec2(1.3, 1.7) + which * 5.0;
	float lean = (hash(vec2(which, 3.0)) - 0.5) * 0.012;
	vec2 side = vec2(-n.y, n.x) * (sin(at.x * 1.9 + at.y) * 0.004 + lean);
	return normalize(vec3(n.x + side.x, sin(at.y * 2.3 + at.x) * 0.0035, n.y + side.y));
}

vec3 outside(vec3 p) {
	return mix(vec3(0.05, 0.05, 0.075), vec3(0.42, 0.27, 0.15), smoothstep(2.2, 0.2, p.y)) * 0.7 * power;
}

// What a pane is and how far along it a point lies. `line` is the line's number.
int pane_at(int way, int line, vec2 p, out float along, out float which) {
	if (way == 0) {
		float s = p.y * ROOT3 / 2.0 / across + ((line & 1) == 0 ? 0.5 : 0.0);
		along = fract(s);
		int i = line * 7 + int(floor(s));
		which = float(i);
		return line >= 0 && line < 5 && s >= 0.0 && s < 7.0 ? upright[i] : MIRROR;
	}
	float c = floor(p.x / across);
	along = fract(p.x / across);
	int i = int(c) * 12 + (way == 1 ? 2 * line - 1 + int(c) : 2 * line - 2 - int(c));
	which = 40.0 + float(i);
	return i >= 0 && i < 48 ? slanted[i] : MIRROR;
}

// Follows a ray from a point inside a triangle until it meets something.
vec3 follow(vec3 from, vec3 rd, float far) {
	vec3 color = vec3(0.0);
	vec3 left = vec3(1.0);
	vec3 cell = floor(lines_at(from.xz));
	vec3 p = from;
	int bounces = 0;
	for (int step_ = 0; step_ < 44; step_++) {
		vec3 speed = vec3(rd.x, dot(rd.xz, normal_of(1)), dot(rd.xz, normal_of(2))) / across;
		vec3 q = lines_at(p.xz);
		vec3 ahead = (cell + step(0.0, speed) - q) / (speed + (step(0.0, speed) * 2.0 - 1.0) * 1e-6);
		ahead = max(ahead, vec3(0.0));
		int way = ahead.x < ahead.y ? (ahead.x < ahead.z ? 0 : 2) : (ahead.y < ahead.z ? 1 : 2);
		float t = ahead[way];
		if (rd.y < 0.0 && p.y + rd.y * t < 0.0) {
			float d = -p.y / rd.y;
			vec3 fog = vec3(exp(-(far + d) * 0.05));
			return color + left * floor_color(p + rd * d, far + d) * fog;
		}
		if (rd.y > 0.0 && p.y + rd.y * t > TOP) {
			return color + left * vec3(0.012, 0.014, 0.022) * power;
		}
		p += rd * t;
		far += t;
		float fade = exp(-far * 0.05);
		int line = int(cell[way] + step(0.0, speed[way]));
		float along;
		float which;
		int kind = pane_at(way, line, p.xz, along, which);
		float edge = across * 2.0 / ROOT3;
		if (min(along, 1.0 - along) * edge < POST * 3.0) { // Near a post. Does the ray meet it?
			vec2 run = way == 0 ? vec2(0.0, 1.0) : (way == 1 ? vec2(ROOT3 / 2.0, 0.5) : vec2(ROOT3 / 2.0, -0.5));
			vec2 post = p.xz + run * (along < 0.5 ? -along : 1.0 - along) * edge;
			vec2 to = p.xz - post;
			float a = dot(rd.xz, rd.xz);
			float b = dot(to, rd.xz);
			float under = b * b - a * (dot(to, to) - POST * POST);
			if (under > 0.0) {
				float d = (-b - sqrt(under)) / a;
				vec3 hit = p + rd * d;
				return color + left * post_color(hit, post, (hit.xz - post) / POST, rd) * fade;
			}
		}
		if (p.y > BEAM || (p.y < KICK && kind != OPEN && kind != WAY_OUT)) {
			return color + left * board_color(p, along * edge + which, far) * fade;
		}
		if (kind == WAY_OUT) {
			return color + left * outside(p) * fade;
		}
		if (kind == MIRROR) {
			float dust = dust_on(p, along, which);
			color += left * dust * dust_color(p) * fade;
			left *= (1.0 - dust) * vec3(0.84, 0.9, 0.85);
			bounces++;
			if (bounces > 9 || left.g < 0.03) {
				break;
			}
			rd = normalize(reflect(rd, bent(normal_of(way), p, which)));
			continue;
		}
		if (kind == GLASS_PANE) {
			float dust = dust_on(p, along, which) * 0.35;
			color += left * dust * dust_color(p) * fade;
			left *= (1.0 - dust) * vec3(0.88, 0.95, 0.91);
		}
		cell[way] += speed[way] >= 0.0 ? 1.0 : -1.0;
	}
	return color + left * vec3(0.02, 0.018, 0.015) * power;
}

// The color of a pane itself, seen from the eye.
vec3 pane_color(int way, float line, out float dust) {
	float along;
	float which;
	pane_at(way, int(line), place.xz, along, which);
	vec3 rd = normalize(place - eye);
	vec2 n = normal_of(way) * (dot(rd.xz, normal_of(way)) > 0.0 ? -1.0 : 1.0);
	dust = dust_on(place, along, which);
	vec3 off = normalize(reflect(rd, bent(n, place, which)));
	float far = distance(place, eye);
	vec3 from = place + vec3(n.x, 0.0, n.y) * 0.004;
	return follow(from, off, far);
}
