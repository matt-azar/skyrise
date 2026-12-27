shader_type spatial;
render_mode unshaded;
// The floor of the great clock, in rings: inlaid lapis, white enamel and gold, with hours, signs, months and stars.
#include "d90_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D rows : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D signs : hint_default_black, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float turned = 0.0; // The ring that carries whoever stands on it.

varying vec3 at;
varying vec3 facing;

const vec3 METAL = vec3(1.0, 0.42, 0.062);
const vec3 NIELLO = vec3(0.035, 0.03, 0.05);

float grain(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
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
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float line(float d, float w, float e) {
	return (1.0 - smoothstep(w - e * 0.7, w + e * 0.7, abs(d))) * clamp(w * 2.6 / e, 0.0, 1.0);
}

float inside(float d, float e) {
	return 1.0 - smoothstep(-e * 0.7, e * 0.7, d);
}

float star(vec2 p, float r, float points, float thin) {
	float ray = abs(fract(atan(p.x, p.y) / TAU * points + 0.5) - 0.5) * 2.0;
	return (length(p) - r * mix(thin, 1.0, pow(abs(1.0 - ray), 1.6))) * 0.7;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 p = at.xz - home.xz;
	float r = length(p);
	float e = max(length(dFdx(at)), length(dFdy(at))) * 0.8;
	float a = atan(p.x, -p.y); // Clockwise from the north, seen from above.
	// Its angle jumps once round, which would spoil the size of the letters there.
	vec2 way = p / max(r, 0.01);
	vec2 gx = vec2(dot(vec2(-way.y, way.x), dFdx(p)) / max(r, 0.01), dot(way, dFdx(p)));
	vec2 gy = vec2(dot(vec2(-way.y, way.x), dFdy(p)) / max(r, 0.01), dot(way, dFdy(p)));
	float broad = cloud(p * 1.7);
	float soft = broad * 0.45 + cloud(p * 6.0) * 0.3 + (finale_detail > 0.25 ? cloud(p * 29.0) : 0.5) * 0.25;
	vec3 lapis = mix(vec3(0.010, 0.030, 0.19), vec3(0.035, 0.115, 0.50), smoothstep(0.28, 0.74, soft));
	// Veins come and go, and never close into rings.
	float vein = smoothstep(0.05, 0.0, abs(cloud(p * vec2(0.6, 1.3) + broad * 0.9) - 0.5)) * smoothstep(0.45, 0.75, cloud(p * 0.31 + 41.0)) * 0.45;
	vec3 white = mix(vec3(0.84, 0.78, 0.67), vec3(0.95, 0.92, 0.84), soft) * (1.0 - vein * 0.4);
	lapis = mix(lapis, vec3(0.3, 0.38, 0.6), vein * 0.4);
	vec2 fleck = p * 70.0;
	float chance = grain(floor(fleck));
	lapis = mix(lapis, METAL, step(0.988, chance) * (1.0 - smoothstep(0.10, 0.34, length(fract(fleck) - 0.5))) * clamp(1.4 - e * 60.0, 0.0, 1.0) * 0.8);
	vec3 color = lapis;
	float gold = 0.0; // Inlaid leaf.
	float dark = 0.0; // Engraved.
	float row = -1.0;
	float band0 = 0.0;
	float band1 = 1.0;
	float round_ = 1.0;
	if (n.y < 0.5) { // The fronts of steps: gold with a wave of leaves.
		gold = 1.0;
		float h = fract((at.y - home.y) / 0.15);
		dark = max(line(h * 0.15 - 0.03, 0.004, e), line(h * 0.15 - 0.12, 0.004, e));
	} else if (r < 2.62) {
		gold = 1.0;
		float ray = star(p, 1.85, 24.0, 0.45);
		dark = max(line(ray, 0.012, e), line(fract(r * 4.0 + 0.5) * 0.25 - 0.125, 0.006, e) * step(1.86, r));
	} else if (r < 4.55) { // Straight rays and wavy ones by turns.
		float t = (r - 2.62) / 1.93;
		float s = a / TAU * 24.0;
		float i = floor(s);
		float wavy = mod(i, 2.0);
		float off = fract(s) - 0.5 + wavy * sin(t * 13.0) * 0.12 * (0.4 + t);
		float d = (abs(off) - mix(0.40, 0.30, wavy) * pow(abs(1.0 - t), 0.8)) * TAU * r / 24.0;
		gold = inside(d, e);
		dark = line(off * TAU * r / 24.0, 0.01, e) * gold * step(t, 0.75);
	} else if (r < 8.75) { // The ring that turns, with the twelve signs drawn by their stars.
		float b = a - turned;
		float edge = min(r - 4.6, 8.7 - r);
		float tooth = abs(fract(b / TAU * (r < 6.6 ? 72.0 : 132.0)) - 0.5) * 2.0;
		color = white;
		gold = max(inside(edge - 0.10 - 0.30 * pow(abs(1.0 - tooth), 0.7), e), line(edge - 0.52, 0.02, e));
		float s = b / TAU * 12.0;
		float i = floor(s);
		float c = (i + 0.5) * TAU / 12.0;
		vec2 q = vec2(sin(b), cos(b)) * r;
		vec2 middle = vec2(sin(c), cos(c)) * 6.65;
		q -= middle;
		q = vec2(q.x * cos(c) - q.y * sin(c), q.x * sin(c) + q.y * cos(c));
		float far = length(q);
		float field = inside(far - 1.38, e);
		color = mix(color, lapis, field);
		gold = max(gold, max(line(far - 1.42, 0.05, e), line(far - 1.28, 0.012, e)));
		float id = 24.0 + mod(i + 12.0, 12.0);
		vec2 on = vec2(q.x, -q.y) / 2.5 + 0.5;
		if (far < 1.22) {
			float d = textureLod(signs, (vec2(mod(id, 8.0), floor(id / 8.0)) + clamp(on, 0.004, 0.996)) / 8.0, log2(max(e / 2.5 * 512.0, 1.0))).r - 0.5;
			gold = max(gold, smoothstep(-0.05, 0.05, d / max(1.0, e * 40.0)));
		} else {
			// Between the rounds, a pair of leaves.
			float k = fract(s) - 0.5;
			vec2 u = vec2((0.5 - abs(k)) * TAU * r / 12.0, r - 6.65);
			float leafed = length(vec2(u.x * 2.4, abs(abs(u.y) - 0.92))) - 0.42;
			dark = max(dark, inside(min(leafed, length(u) - 0.13), e) * (1.0 - field));
		}
	} else if (r < 9.95) {
		row = 0.0;
		band0 = 8.78;
		band1 = 9.93;
	} else if (r < 12.1) { // Where the first twelve lamps stand.
		gold = 1.0;
		float s = a / TAU * 24.0;
		float wave_ = sin(s * TAU) * 0.55;
		float d = min(abs(r - 11.02 - wave_), abs(r - 11.02 + wave_)) * 0.75;
		dark = max(line(d - 0.09, 0.014, e), line(d - 0.045, 0.006, e));
		float eye = length(vec2((fract(s * 2.0 + 0.5) - 0.5) * TAU * r / 48.0, r - 11.02));
		dark = max(dark, line(eye - 0.22, 0.02, e));
		color = lapis;
		gold = 1.0 - inside(eye - 0.17, e);
	} else if (r < 13.52) { // A small night.
		vec2 q = vec2(a / TAU * 96.0, (r - 12.1) * 1.3);
		q.x += floor(q.y) * 0.5;
		vec2 c = (fract(q) - 0.5) * vec2(TAU * r / 96.0, 0.77);
		gold = inside(star(c, mix(0.15, 0.29, grain(floor(q))), 8.0, 0.3), e);
	} else if (r < 15.62) {
		color = white;
	} else if (r < 17.0) {
		color = white;
		row = 1.0;
		band0 = 15.8;
		band1 = 16.85;
	} else if (r < 20.3) { // Where the second twelve stand: rounds within rounds.
		float s = a / TAU * 12.0;
		vec2 u = vec2((fract(s) - 0.5) * TAU * r / 12.0, r - 18.65);
		float far = length(u);
		color = lapis;
		gold = max(line(far - 1.45, 0.06, e), max(line(far - 1.25, 0.015, e), line(far - 0.98, 0.03, e)));
		float ray = star(u, 1.22, 16.0, 0.72);
		gold = max(gold, inside(ray, e) * step(1.0, far));
		color = mix(color, white, inside(far - 0.95, e));
		vec2 v = vec2((fract(s + 0.5) - 0.5) * TAU * r / 12.0, r - 18.65);
		float cross_ = star(v, 1.75, 4.0, 0.16);
		gold = max(gold, inside(cross_, e) * step(1.5, far));
		float small = star(v, 0.8, 8.0, 0.4);
		gold = max(gold, inside(small, e));
		dark = line(cross_ + 0.09, 0.01, e) * step(1.5, far);
	} else if (r < 22.02) {
		gold = 1.0;
		row = 2.0;
		band0 = 20.55;
		band1 = 21.8;
	} else if (r < 24.12) {
		color = white;
	} else if (r < 25.9) {
		row = 3.0;
		round_ = 2.0;
		band0 = 24.4;
		band1 = 25.6;
	} else if (r < 33.0) { // Paths of the planets, with the wanderers on them.
		float s = a / TAU * 48.0;
		float t = (r - 25.9) / 7.1;
		float ray = (abs(fract(s) - 0.5) - 0.5 * (1.0 - t) * (mod(floor(s), 2.0) < 0.5 ? 1.0 : 0.55)) * TAU * r / 48.0;
		color = mix(lapis, white, inside(ray, e));
		gold = line(ray, 0.022, e);
		for (int i = 0; i < 4; i++) {
			float path = 27.4 + float(i) * 1.4;
			float off = sin(a + float(i) * 1.9) * 0.3;
			gold = max(gold, line(r - path - off, 0.028, e));
			float count = 6.0 + float(i) * 2.0;
			float spot = fract(a / TAU * count + float(i) * 0.31);
			vec2 u = vec2((spot - 0.5) * TAU * r / count, r - path - off);
			float ball = length(u) - 0.24;
			color = mix(color, i % 2 == 0 ? vec3(0.5, 0.04, 0.03) : lapis, inside(ball, e));
			gold = max(gold * (1.0 - inside(ball, e)), line(ball, 0.035, e));
		}
	} else { // Squares of gold and white, larger outward.
		float s = a / TAU * 192.0;
		float t = (r - 33.0) / 1.2;
		float each = mod(floor(s) + floor(t), 2.0);
		vec2 c = vec2((fract(s) - 0.5) * TAU * r / 192.0, (fract(t) - 0.5) * 1.2);
		float half_ = TAU * r / 384.0;
		float edge = min(half_ - abs(c.x), 0.6 - abs(c.y));
		color = each < 0.5 ? white : lapis;
		float far = length(c);
		if (each < 0.5) { // A lapis round with a star in it, and a leaf toward each corner.
			color = mix(color, lapis, inside(far - 0.27, e));
			gold = max(line(far - 0.29, 0.016, e), inside(star(c, 0.23, 8.0, 0.36), e));
			vec2 q = abs(c) / vec2(half_, 0.6);
			vec2 u = vec2(q.x - q.y, q.x + q.y - 1.36) * 0.42;
			gold = max(gold, inside(length(u * vec2(2.4, 1.0)) - 0.17, e));
			dark = line(edge - 0.045, 0.006, e);
		} else { // A gold flower of four and four.
			float flower = star(c, 0.52, 4.0, 0.2);
			gold = max(inside(flower, e), inside(star(mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * c, 0.4, 4.0, 0.2), e));
			dark = max(line(flower + 0.05, 0.007, e), line(far - 0.06, 0.012, e)) * gold;
			gold = max(gold, line(edge - 0.06, 0.01, e));
		}
		gold = max(gold, line(edge, 0.02, e));
	}
	if (row > -0.5) {
		float v = (band1 - r) / (band1 - band0);
		if (row != 2.0) {
			color = row == 1.0 ? white : lapis;
		}
		if (v > 0.0 && v < 1.0) {
			vec2 q = vec2(a / TAU * round_ + (row == 0.0 ? 0.5 / 24.0 : 0.0), (row + clamp(v, 0.01, 0.99)) * 0.15625);
			vec2 size = vec2(round_ / TAU * 8192.0, 160.0 / (band1 - band0));
			vec2 dx = vec2(gx.x * round_ / TAU, -gx.y * 0.15625 / (band1 - band0));
			vec2 dy = vec2(gy.x * round_ / TAU, -gy.y * 0.15625 / (band1 - band0));
			float d = textureGrad(rows, q, dx, dy).r - 0.5;
			float word = smoothstep(-0.07, 0.07, d / max(1.0, e * size.y * 0.1));
			if (row == 0.0 || row == 3.0) {
				gold = max(gold, word);
			} else {
				dark = max(dark, word);
			}
		}
	}
	// Thin gold and dark lines part the rings.
	float lines[12] = float[](2.62, 4.57, 8.74, 9.96, 12.1, 13.44, 15.72, 17.0, 20.32, 21.95, 25.9, 33.0);
	if (n.y > 0.5) {
		for (int i = 0; i < 12; i++) {
			gold = max(gold, line(r - lines[i], 0.045, e));
			dark = max(dark, line(abs(r - lines[i]) - 0.055, 0.009, e));
		}
	}
	vec2 leaf = p / 0.21;
	leaf.x += floor(leaf.y) * 0.37;
	float fine = clamp(1.5 - e * 50.0, 0.0, 1.0);
	vec3 metal_ = METAL * mix(vec3(1.0), vec3(0.88, 0.82, 0.74), grain(floor(leaf)) * fine * 0.4 + soft * 0.45);
	color = mix(color, metal_, gold);
	color = mix(color, NIELLO, dark * 0.9);
	gold *= 1.0 - dark * 0.7;
	n = normalize(n + (vec3(grain(floor(leaf)), 0.5, grain(floor(leaf) + 9.0)) - 0.5) * 0.008 * fine * gold + vec3(broad - 0.5, 0.0, soft - 0.5) * 0.05 * gold);
	// The lamps' feet darken the floor round them.
	float open = 1.0;
	for (int ring = 0; ring < 2; ring++) {
		float c = (floor(a / APART) + 0.5) * APART;
		float far = length(p - vec2(sin(c), -cos(c)) * FAR[ring]);
		open *= mix(0.35, 1.0, smoothstep(0.95, 2.1, far));
	}
	open *= mix(0.55, 1.0, smoothstep(39.6, 36.5, r));
	ALBEDO = d90_shade(at, n, view, color, gold, mix(0.45, 0.2, gold), open);
}
