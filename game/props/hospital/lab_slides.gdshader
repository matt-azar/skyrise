shader_type canvas_item;
// What Miss Vale's microscope sees, in units of a tenth of a millimeter. Each slide
// says how it looks in plain light, how much it scatters (the dark field) and how
// far it turns polarized light, and the lamp's three settings make a picture of that.

uniform int slide = 0;
uniform vec2 stage = vec2(0.0);
uniform float field = 5.0;
uniform float clock = 0.0;
uniform float lighting = 0.0; // 0 plain, 1 dark field, 2 crossed polarizers. Between them while it turns.
uniform float depth = 0.0; // Which layer the lens is on, from the focus.
uniform float awake = 0.0; // The last slide has noticed.
uniform float lamp = 1.0; // Its small lamp, a little behind the real one.

struct Seen {
	vec3 plain;
	float scatter;
	float retard; // Nanometers.
	float way; // The angle of the fibers or crystals.
	vec3 tint; // In the dark field.
};

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0;
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash2(vec2 p) {
	float n = hash(p);
	return vec2(n, hash(p + n + 17.3));
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float sum = 0.0, size = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += noise(p) * size;
		p = p * 2.03 + 7.1;
		size *= 0.5;
	}
	return sum;
}

mat2 turned(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

float box(vec2 p, vec2 size) {
	vec2 d = abs(p) - size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 way = b - a;
	return distance(p, a + way * clamp(dot(p - a, way) / dot(way, way), 0.0, 1.0));
}

vec4 cells(vec2 p) {
	vec2 home = floor(p);
	vec4 best = vec4(9.0, 9.0, 0.0, 0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = home + vec2(float(x), float(y));
			float d = distance(p, cell + 0.15 + 0.7 * hash2(cell));
			if (d < best.x) {
				best = vec4(d, best.x, cell);
			} else if (d < best.y) {
				best.y = d;
			}
		}
	}
	return best;
}

// The colors a crystal makes between crossed polarizers.
vec3 rainbow(float retard) {
	vec3 s = sin(3.14159 * retard / vec3(640.0, 540.0, 450.0));
	return s * s;
}

// Rolling green globes of Volvox with their young inside, Euglena, and a chain of diatoms.
Seen pond(vec2 p, float px) {
	Seen s;
	s.plain = mix(vec3(0.86, 0.91, 0.80), vec3(0.76, 0.85, 0.72), fbm(p * 0.9 + clock * 0.008));
	s.scatter = 0.03;
	s.retard = 0.0;
	s.way = 0.0;
	s.tint = vec3(0.55, 0.9, 0.35);
	for (int k = 0; k < 2; k++) { // Boxes of glass, joined corner to corner.
		vec2 q = turned(0.7 + float(k) * 1.7) * p - vec2(0.0, 1.25 - float(k) * 2.9);
		q.y += 0.16 * sin(q.x * 0.6 + clock * 0.05 + float(k) * 2.0);
		float at = floor(q.x / 0.3);
		vec2 c = vec2((fract(q.x / 0.3) - 0.5) * 0.3, q.y - (mod(at, 2.0) - 0.5) * 0.05);
		float d = box(c, vec2(0.125, 0.055)) - 0.012;
		float shell = smoothstep(px, -px, d);
		float marks = smoothstep(0.4, 0.8, sin(c.x * 260.0)) * step(0.02, abs(c.y));
		s.plain = mix(s.plain, vec3(0.80, 0.72, 0.42) - 0.12 * marks, shell * 0.75);
		s.plain = mix(s.plain, vec3(0.62, 0.42, 0.10), shell * smoothstep(0.05, 0.03, length(abs(c) - vec2(0.05, 0.0))) * 0.7);
		s.plain *= 1.0 - 0.55 * smoothstep(0.012 + px, 0.002, abs(d));
		s.scatter = max(s.scatter, smoothstep(0.014 + px, 0.0, abs(d)) + marks * shell * 0.5);
	}
	vec2 small = floor(p / 0.8);
	for (int i = 0; i < 9; i++) { // Euglena, green and spindle-shaped, corkscrewing.
		vec2 n = small + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		vec2 h = hash2(n + 0.9);
		if (h.x < 0.62) {
			continue;
		}
		float t = clock * (0.25 + 0.2 * h.y) + h.x * 40.0;
		vec2 at = (n + 0.5) * 0.8 + 0.36 * vec2(sin(t), sin(t * 1.4 + h.y * 9.0));
		vec2 way = normalize(vec2(cos(t), 1.4 * cos(t * 1.4 + h.y * 9.0)));
		vec2 q = vec2(dot(p - at, way), dot(p - at, vec2(-way.y, way.x)));
		q.y += 0.012 * sin(q.x * 26.0 + clock * 5.0);
		float body = abs(q.y) - 0.036 * pow(max(cos(clamp(q.x * 9.2, -1.57, 1.57)), 0.0), 0.7);
		float inside = smoothstep(px, -px, body) * step(abs(q.x), 0.17);
		s.plain = mix(s.plain, vec3(0.22, 0.52, 0.16) * (0.75 + 0.6 * noise(q * 120.0)), inside * 0.92);
		s.plain = mix(s.plain, vec3(0.86, 0.16, 0.06), smoothstep(0.012, 0.007, length(q - vec2(0.105, 0.007))));
		float whip = abs(q.y - 0.015 * sin(q.x * 60.0 - clock * 20.0)) * step(0.15, q.x) + step(q.x, 0.15) + step(0.33, q.x);
		s.plain *= 1.0 - 0.45 * smoothstep(0.004 + px, 0.0, whip);
		s.scatter = max(s.scatter, inside * 0.5 + smoothstep(0.012, 0.0, abs(body)) * step(abs(q.x), 0.17));
	}
	vec2 home = floor(p / 1.9);
	for (int i = 0; i < 9; i++) {
		vec2 n = home + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		vec2 h = hash2(n + 4.1);
		if (h.x < 0.22) {
			continue;
		}
		float size = 0.34 + 0.24 * h.y;
		vec2 at = (n + 0.5) * 1.9 + 0.36 * vec2(sin(clock * 0.09 + h.x * 30.0), cos(clock * 0.07 + h.y * 30.0));
		vec2 q = (p - at) / size;
		float r = length(q);
		if (r > 1.06) {
			continue;
		}
		float edge = px / size;
		s.plain = mix(s.plain, vec3(0.72, 0.86, 0.62), smoothstep(1.0, 1.0 - edge * 2.0, r) * 0.45);
		mat2 spin = turned(clock * (0.16 + 0.1 * h.x) + h.y * 6.0);
		for (int young = 0; young < 5; young++) { // The next generation turns with it, inside.
			vec3 v = vec3(sin(float(young) * 2.4 + h.x * 9.0) * 0.5, cos(float(young) * 1.7) * 0.42, cos(float(young) * 2.4 + h.x * 9.0) * 0.5);
			v.xz = spin * v.xz;
			float d = length(q - v.xy);
			float wide = 0.17 + 0.03 * sin(float(young) * 5.0);
			float grain = noise((q - v.xy) * 38.0 + float(young) * 7.0);
			vec3 green = mix(vec3(0.16, 0.42, 0.10), vec3(0.38, 0.66, 0.20), grain) * (0.8 + 0.3 * v.z);
			float ball = smoothstep(wide, wide - 0.02 - edge, d);
			s.plain = mix(s.plain, green * (1.15 - 0.6 * d / wide), ball * (0.75 + 0.2 * v.z));
			s.scatter = max(s.scatter, ball * (0.4 + 0.5 * grain));
		}
		for (int side = 0; side < 2; side++) { // The cells of its skin, on the near side and the far one.
			float z = sqrt(max(1.0 - r * r, 0.0)) * (side == 0 ? 1.0 : -1.0);
			vec3 v = vec3(q, z);
			v.xz = spin * v.xz;
			vec2 round_it = vec2(atan(v.x, v.z), asin(clamp(v.y, -1.0, 1.0)));
			float row = floor(round_it.y * 9.0);
			float around = max(floor(57.0 * cos((row + 0.5) / 9.0)), 3.0);
			vec2 c = vec2(round_it.x / 6.28318 * around + 0.5 * mod(row, 2.0), round_it.y * 9.0);
			vec2 off = (fract(c) - 0.5) * vec2(1.0, 1.0);
			float soft = clamp(edge * 9.0 / max(abs(z), 0.2), 0.02, 0.4) + 0.12 * abs(z * 0.5 - 0.5 - depth * 0.4);
			float cell = smoothstep(0.2 + soft, 0.2 - soft, length(off)) * smoothstep(1.0, 0.97, r);
			s.plain = mix(s.plain, vec3(0.20, 0.48, 0.10), cell * (side == 0 ? 0.85 : 0.35));
			s.scatter = max(s.scatter, cell * (side == 0 ? 0.95 : 0.35));
		}
		float rim = smoothstep(0.03 + edge, 0.0, abs(r - 0.99));
		s.plain *= 1.0 - 0.32 * rim;
		s.scatter = max(s.scatter, rim * 0.5);
	}
	return s;
}

// Red cells adrift, thinner in the middle, and one white cell with somewhere to be.
Seen blood(vec2 p, float px) {
	Seen s;
	s.plain = vec3(0.97, 0.93, 0.84) - 0.03 * fbm(p * 2.0);
	s.scatter = 0.02;
	s.retard = 0.0;
	s.way = 0.0;
	s.tint = vec3(1.0, 0.45, 0.28);
	for (int layer = 0; layer < 3; layer++) {
		float pitch = 0.125;
		vec2 drift = vec2(clock * (0.010 + 0.006 * float(layer)) + float(layer) * 0.37, float(layer) * 0.51 + 0.02 * sin(clock * 0.1 + float(layer)));
		vec2 q = turned(float(layer) * 0.9) * p + drift;
		vec2 home = floor(q / pitch);
		for (int i = 0; i < 9; i++) {
			vec2 n = home + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
			vec2 h = hash2(n + float(layer) * 31.0);
			if (h.x < 0.38 + 0.35 * noise(n * 0.21 + float(layer) * 3.0)) {
				continue;
			}
			vec2 at = (n + 0.5 + 0.3 * (h - 0.5) + 0.05 * vec2(sin(clock * 0.4 + h.x * 40.0), cos(clock * 0.3 + h.y * 40.0))) * pitch;
			float tip = 1.0 + 1.6 * smoothstep(0.86, 1.0, sin(clock * 0.12 + h.y * 60.0)); // Now and then one turns over.
			vec2 c = turned(h.y * 6.28) * (q - at);
			c.y *= tip;
			float r = length(c) / (0.037 * (0.94 + 0.12 * h.x));
			if (r < 1.3) {
				float soft = px / 0.037;
				float thick = (0.34 + 0.9 * r * r - 0.5 * r * r * r * r) * smoothstep(1.0 + soft, 1.0 - soft, r) * mix(1.0, 1.5, clamp(tip - 1.0, 0.0, 1.0));
				s.plain *= exp(-thick * vec3(0.16, 0.86, 0.92));
				s.plain *= 1.0 - 0.16 * smoothstep(0.1 + soft, 0.0, abs(r - 1.0));
				s.scatter = max(s.scatter, smoothstep(0.16 + soft, 0.0, abs(r - 0.98)) * 0.9 + 0.1 * thick);
			}
		}
	}
	vec2 wide = floor(p / 1.7);
	for (int i = 0; i < 9; i++) {
		vec2 n = wide + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		vec2 h = hash2(n + 2.2);
		if (h.x < 0.45 && length(n) > 0.5) {
			continue;
		}
		float t = clock * 0.05 + h.y * 20.0;
		vec2 at = (n + 0.5) * 1.7 + 0.5 * vec2(sin(t), cos(t * 0.8));
		vec2 q = p - at;
		float a = atan(q.y, q.x);
		float reach = 0.072 + 0.012 * sin(a * 3.0 + clock * 0.5) + 0.008 * sin(a * 5.0 - clock * 0.7 + h.x * 9.0) + 0.02 * max(cos(a - t * 2.0), 0.0);
		float d = length(q) - reach;
		float inside = smoothstep(px, -px, d);
		vec3 jelly = vec3(0.86, 0.83, 0.90) - 0.16 * smoothstep(0.5, 0.75, noise(q * 170.0 + clock * 0.4));
		for (int lobe = 0; lobe < 3; lobe++) {
			vec2 l = q - 0.03 * vec2(cos(float(lobe) * 1.9 + t), sin(float(lobe) * 1.9 + t));
			jelly = mix(jelly, vec3(0.42, 0.26, 0.62) * (0.8 + 0.4 * noise(l * 200.0)), smoothstep(0.027, 0.022, length(l * vec2(1.0, 1.15))));
		}
		s.plain = mix(s.plain, jelly * (0.8 + 0.2 * smoothstep(0.0, -0.02, d)), inside * 0.95);
		s.scatter = mix(s.scatter, 0.25 + 0.7 * smoothstep(0.5, 0.75, noise(q * 170.0 + clock * 0.4)) + smoothstep(0.008, 0.0, abs(d)), inside);
	}
	return s;
}

// A six-armed snow crystal. It grows a little and thinks better of it.
Seen snow(vec2 p, float px) {
	Seen s;
	s.plain = mix(vec3(0.60, 0.72, 0.90), vec3(0.78, 0.87, 0.97), smoothstep(-3.0, 3.0, p.y - p.x * 0.4));
	s.scatter = 0.015;
	s.retard = 0.0;
	s.tint = vec3(0.65, 0.82, 1.0);
	float a = atan(p.y, p.x), r = length(p);
	float part = 1.0471976;
	float arm = floor(a / part + 0.5);
	s.way = arm * part + 0.4;
	a = abs(mod(a + part * 0.5, part) - part * 0.5);
	vec2 q = r * vec2(cos(a), sin(a));
	float grown = 1.0 + 0.06 * sin(clock * 0.12);
	float tip = 2.75 * grown;
	float d = max(q.y - 0.055 * (1.0 - 0.6 * q.x / tip), q.x - tip);
	float veins = q.y;
	for (int i = 0; i < 11; i++) {
		float at = 0.72 + float(i) * 0.18 * grown;
		float long = (0.26 + 0.72 * abs(sin(float(i) * 1.9 + 0.6))) * smoothstep(tip + 0.15, 1.3, at) * mix(0.6, 1.0, smoothstep(0.6, 1.2, at));
		vec2 b = turned(-part) * (q - vec2(at, 0.0));
		float along = clamp(b.x, 0.0, long);
		float plate = 0.03 + 0.05 * smoothstep(long - 0.24, long - 0.05, b.x) * step(0.55, hash(vec2(float(i), 3.0)));
		float branch = max(abs(b.y) - plate * smoothstep(long + 0.02, long - 0.09, b.x), max(-b.x, b.x - long));
		d = min(d, branch);
		veins = min(veins, abs(b.y) + step(long, b.x) + step(b.x, 0.0));
		float home = (clamp(floor(b.x / 0.115), 0.0, max(floor(long / 0.115) - 1.0, 0.0)) + 0.5) * 0.115;
		vec2 t = turned(-part) * vec2(b.x - home, abs(b.y));
		d = min(d, max(abs(t.y) - 0.012, max(-t.x, t.x - 0.13 * (1.0 - home / max(long, 0.01)))));
	}
	float side = q.x; // Flat sides of the six-cornered middle.
	d = min(d, side - 0.66);
	float ice = smoothstep(px, -px, d);
	float steps = 0.0;
	for (int i = 0; i < 4; i++) {
		float ring = 0.18 + float(i) * 0.135;
		steps += smoothstep(0.016 + px, 0.0, abs(side - ring)) * (0.4 + 0.6 * step(q.y, 0.05 + 0.09 * float(i)));
	}
	steps *= step(side, 0.66);
	float rib = smoothstep(0.012 + px, 0.0, veins) * ice;
	float edge = smoothstep(0.026 + px, 0.0, abs(d));
	s.plain = mix(s.plain, s.plain * 0.9 + 0.12, ice);
	s.plain *= 1.0 - 0.58 * edge * ice - 0.34 * rib - 0.34 * steps * ice;
	s.plain += 0.2 * smoothstep(0.03, 0.0, abs(d + 0.035)) * ice;
	vec4 air = cells(p * 9.0);
	float bubble = smoothstep(0.05, 0.0, abs(air.x - 0.11)) * step(0.88, hash(air.zw)) * ice;
	s.plain *= 1.0 - 0.4 * bubble;
	s.scatter = max(s.scatter, edge * 1.1 + rib * 0.6 * ice + steps * 0.6 * ice + bubble * 0.7 + ice * 0.09);
	s.retard = ice * (190.0 + 520.0 * smoothstep(0.0, -0.3, d) + 130.0 * steps + 90.0 * fbm(p * 2.0));
	return s;
}

// The corner of a cobalt postage stamp: teeth, fibers, and an engraved tower with its rays.
Seen stamp(vec2 p, float px) {
	Seen s;
	vec2 q = turned(0.05) * p + vec2(1.9, 1.7);
	s.plain = vec3(0.10, 0.09, 0.09) + 0.03 * fbm(p * 8.0);
	s.scatter = 0.02;
	s.tint = vec3(1.0, 0.95, 0.85);
	float pitch = 0.86;
	float hole = min(length(vec2((fract(q.x / pitch) - 0.5) * pitch, q.y)), length(vec2(q.x, (fract(q.y / pitch) - 0.5) * pitch))) - 0.27;
	float ragged = 0.05 * (fbm(q * 14.0) - 0.45) * smoothstep(0.3, 0.0, min(q.x, q.y));
	float d = max(-min(q.x, q.y) + ragged * 2.0, -hole + ragged * 0.4);
	float paper = smoothstep(0.012, -0.012, d);
	float weave = fbm(q * vec2(9.0, 3.0)) * 0.5 + fbm(turned(1.1) * q * vec2(22.0, 5.0)) * 0.5;
	vec3 sheet = vec3(0.93, 0.88, 0.76) * (0.82 + 0.3 * weave);
	// Torn fibers that hang out of the teeth.
	float hair = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 f = turned(float(i) * 2.1 + 0.4) * q;
		f.y += 0.05 * sin(f.x * 6.0 + float(i));
		float each = floor(f.y / 0.16);
		float gate = step(0.5, hash(vec2(each, floor(f.x / 0.5) + float(i) * 9.0)));
		hair = max(hair, smoothstep(0.007 + px, 0.002, abs(fract(f.y / 0.16) - 0.5) * 0.16) * gate);
	}
	float near = smoothstep(0.17, 0.0, d);
	s.plain = mix(s.plain, vec3(0.80, 0.74, 0.62), hair * near * 0.8);
	s.plain = mix(s.plain, sheet, paper);
	// The picture: how dark it should be, then lines that swell to make it so.
	vec2 v = q - vec2(0.62);
	float dark = 0.0;
	if (min(v.x, v.y) > 0.0) {
		vec2 sun = v - vec2(1.9, 2.7);
		dark = 0.16 + 0.12 * step(0.0, sin(atan(sun.y, sun.x) * 22.0));
		dark = mix(dark, 0.0, smoothstep(0.66, 0.64, length(sun)));
		float half_wide = v.y < 2.1 ? 0.55 : (v.y < 2.9 ? 0.4 : (v.y < 3.4 ? 0.22 : 0.05));
		float tower = step(abs(v.x - 1.9), half_wide) * step(v.y, 4.1);
		float panes = step(0.3, fract((v.x - 1.9) * 7.0 + 0.5)) * step(0.35, fract(v.y * 6.0));
		dark = mix(dark, v.x > 1.9 ? 0.85 - 0.45 * panes : 0.5 - 0.32 * panes, tower);
		dark = mix(dark, 0.62, step(v.y, 0.34));
		float frame = min(v.x, v.y);
		dark = mix(dark, 0.95, smoothstep(0.17, 0.16, frame) * step(0.05, frame));
		dark = mix(dark, 0.0, smoothstep(0.05, 0.04, frame));
		float swell = 0.05 * (0.96 * dark + 0.02);
		float line_a = abs(fract((v.y + 0.012 * sin(v.x * 5.0)) / 0.1) - 0.5) * 0.1;
		float line_b = abs(fract((v.x + v.y * 0.6) / 0.1) - 0.5) * 0.1;
		float soak = 0.007 * (fbm(q * 40.0) - 0.45);
		float ink = smoothstep(swell + 0.006, swell - 0.004, line_a + soak) * step(0.03, dark);
		ink = max(ink, smoothstep(0.024, 0.014, line_b + soak) * step(0.45, dark));
		ink *= smoothstep(0.0, 0.015, d < 0.0 ? -d : 0.0);
		s.plain = mix(s.plain, vec3(0.07, 0.14, 0.44) * (0.7 + 0.5 * weave), ink * 0.94);
	}
	// A postmark went over the corner, in a hurry.
	vec2 m = q - vec2(5.2, 0.4);
	float mark = max(smoothstep(0.09, 0.05, abs(length(m) - 2.7)), smoothstep(0.07, 0.04, abs(length(m) - 2.25)));
	mark *= smoothstep(0.35, 0.6, fbm(q * 5.0)) * paper;
	s.plain = mix(s.plain, vec3(0.08, 0.07, 0.07), mark * 0.8);
	s.scatter = dot(s.plain, vec3(0.33)) * 0.8 + hair * near * 0.7;
	s.tint = s.plain / max(dot(s.plain, vec3(0.33)), 0.05);
	s.way = weave * 9.0 + (hair > 0.5 ? 1.0 : 0.0);
	s.retard = max(paper * (0.35 + 0.65 * weave), hair * near) * 420.0 * smoothstep(0.05, 0.5, dot(s.plain, vec3(0.33)));
	return s;
}

// Tiles of a peacock butterfly's wing, where the eye is painted.
Seen butterfly(vec2 p, float px) {
	Seen s;
	s.plain = vec3(0.05, 0.03, 0.03);
	p = turned(-0.22) * p;
	vec2 pitch = vec2(0.27, 0.34);
	for (int back = 3; back >= 0; back--) {
		float row = floor(p.y / pitch.y) + float(back) - 1.0;
		float shift = 0.5 * mod(row, 2.0);
		float column = floor(p.x / pitch.x + shift);
		vec2 h = hash2(vec2(column, row) + 40.0);
		if (h.x > 0.988) {
			continue;
		}
		vec2 at = vec2((column - shift + 0.5) * pitch.x + (h.x - 0.5) * 0.03, row * pitch.y);
		vec2 q = turned((h.y - 0.5) * 0.2) * (p - at);
		float wide = 0.142;
		float u = q.x / wide;
		float top = -0.53 + 0.05 * abs(sin(u * 4.71)) + 0.13 * pow(abs(u), 4.0);
		float d = max(abs(q.x) - wide * (0.86 + 0.14 * smoothstep(0.25, -0.4, q.y)), max(top - q.y, q.y - 0.36));
		if (d < 0.0) {
			vec2 eye = (at - vec2(0.5, 0.35)) * vec2(1.0, 1.18) + 0.16 * (h - 0.5);
			float r = length(eye);
			vec3 paint = vec3(0.62, 0.20, 0.07) * (0.75 + 0.5 * h.y);
			paint = mix(paint, vec3(0.92, 0.72, 0.36), smoothstep(2.3, 2.1, r));
			paint = mix(paint, vec3(0.07, 0.045, 0.06), smoothstep(1.75, 1.65, r));
			float sheen = 0.5 + 0.5 * sin(clock * 0.3 + p.x * 1.4 + h.y * 1.5);
			paint = mix(paint, mix(vec3(0.05, 0.12, 0.55), vec3(0.32, 0.52, 1.0), sheen), smoothstep(1.2, 1.1, r - 0.25 * eye.x));
			paint = mix(paint, vec3(0.96, 0.93, 0.98), step(r, 0.35) + step(0.93, h.x) * smoothstep(1.5, 1.2, r) * 0.6);
			float seen = clamp(1.0 - px * 130.0, 0.0, 1.0);
			float rib = 0.5 + 0.5 * cos(q.x * 480.0);
			float rung = 0.5 + 0.5 * cos(q.y * 1300.0);
			vec3 c = paint * (0.62 + 0.5 * smoothstep(-0.5, -0.1, q.y) * 0.4 + 0.4 * mix(0.5, rib, seen));
			c += paint * rib * rung * clamp(1.0 - px * 500.0, 0.0, 1.0) * 0.5;
			c *= 0.35 + 0.65 * smoothstep(0.0, -0.028, d);
			c += (paint * 0.7 + 0.2) * smoothstep(0.012, 0.0, abs(d + 0.008)) * 0.55;
			s.plain = c;
		}
	}
	s.plain *= 1.15;
	s.scatter = dot(s.plain, vec3(0.4));
	s.tint = s.plain / max(dot(s.plain, vec3(0.33)), 0.04);
	s.retard = s.scatter * 90.0;
	s.way = 0.7;
	return s;
}

// Salt is cubes, and sugar is not. Only one of them answers to polarized light.
Seen crystals(vec2 p, float px) {
	Seen s;
	s.plain = vec3(0.88, 0.92, 0.95) - 0.03 * fbm(p * 1.5);
	s.scatter = 0.015;
	s.retard = 0.0;
	s.way = 0.0;
	s.tint = vec3(0.85, 0.93, 1.0);
	vec2 home = floor(p / 1.05);
	for (int i = 0; i < 9; i++) {
		vec2 n = home + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		vec2 h = hash2(n + 12.7);
		if (h.x < 0.14) {
			continue;
		}
		vec2 q = p - (n + 0.5 + 0.34 * (h - 0.5)) * 1.05;
		float spin = h.y * 6.28 + h.x * 3.0;
		q = turned(spin) * q;
		bool sugar = fract(h.x * 7.3) > 0.52;
		float size = 0.27 + 0.17 * h.y;
		float d, facet = 0.0, shade = 1.0;
		if (sugar) {
			d = -9.0; // A slab with six uneven sides, and a smaller one on top.
			float inner = -9.0;
			for (int k = 0; k < 6; k++) {
				float a = float(k) * 1.0472 + 0.35 * sin(float(k) * 2.0 + h.x * 20.0);
				float out_to = size * (0.8 + 0.35 * hash(vec2(float(k), h.x * 9.0)));
				float side = dot(q, vec2(cos(a), sin(a) * 0.9)) - out_to;
				if (side > d) {
					d = side;
					shade = 0.72 + 0.35 * sin(a + spin + 1.0);
				}
				inner = max(inner, side + size * 0.3);
			}
			facet = smoothstep(px, -px, inner);
		} else {
			d = box(q, vec2(size * 0.86, size * (0.7 + 0.16 * h.x)));
			shade = abs(q.x) > abs(q.y) ? 0.8 + 0.18 * sign(q.x) : 0.9 + 0.12 * sign(q.y);
			facet = smoothstep(px, -px, d + size * 0.24);
		}
		float inside = smoothstep(px, -px, d);
		if (inside <= 0.0) {
			continue;
		}
		float edge = smoothstep(0.022 + px, 0.0, abs(d)) + 0.7 * smoothstep(0.012 + px, 0.0, abs(d + size * (sugar ? 0.3 : 0.24)));
		float stairs = 0.0;
		if (!sugar) { // Salt dries in square steps.
			float in_from = -d / size;
			stairs = smoothstep(0.75, 1.0, cos(in_from * 60.0)) * step(0.3, in_from) * step(in_from, 0.8);
		}
		vec4 flaw = cells(q * 12.0 + h * 20.0);
		float fleck = smoothstep(0.09, 0.05, flaw.x) * step(0.86, hash(flaw.zw));
		vec3 c = vec3(0.95, 0.97, 1.0) * mix(shade, 1.04, facet);
		c *= 1.0 - 0.6 * clamp(edge, 0.0, 1.0) - 0.3 * stairs - 0.45 * fleck;
		s.plain = mix(s.plain, c, inside);
		s.scatter = max(s.scatter, inside * (0.07 + 0.9 * edge + 0.5 * stairs + fleck));
		if (sugar) {
			s.retard = mix(s.retard, 380.0 + 900.0 * h.y + 700.0 * clamp(-d / size, 0.0, 0.32) + 160.0 * facet * h.x + 60.0 * fbm(q * 5.0), inside);
			s.way = spin + 0.5 + clock * 0.05;
		} else {
			s.retard = mix(s.retard, 18.0 * edge, inside);
			s.way = 0.78;
		}
	}
	return s;
}

// A patch of hospital linen with a cobalt stripe, and one golden hair.
Seen thread(vec2 p, float px) {
	Seen s;
	s.plain = vec3(0.10, 0.09, 0.10);
	s.scatter = 0.02;
	s.retard = 0.0;
	s.way = 0.0;
	p = turned(0.12) * p;
	float pitch = 0.62;
	vec2 cell = floor(p / pitch);
	vec2 f = (fract(p / pitch) - 0.5) * pitch;
	float over = mod(cell.x + cell.y, 2.0);
	for (int layer = 0; layer < 2; layer++) {
		bool across = (layer == 1) == (over > 0.5); // The upper yarn is drawn last.
		float along = across ? p.x : p.y;
		float off = across ? f.y : f.x;
		float name = across ? cell.y : cell.x + 57.0;
		off += 0.022 * sin(along * 3.0 + name * 2.0);
		float wide = 0.255 + 0.02 * sin(along * 7.0 + name);
		float u = off / wide;
		if (abs(u) > 1.0) {
			continue;
		}
		float bend = sqrt(1.0 - u * u);
		float in_cell = across ? f.x : f.y;
		float lift = layer == 1 ? cos(in_cell / pitch * 3.14159) : 0.25;
		float ply = asin(u) * 0.42 + along * 0.85; // Fibers wind round the yarn.
		float fiber = fbm(vec2(ply * 34.0, along * 2.0 - ply * 3.0 + name * 9.0));
		float strand = smoothstep(0.2, 0.8, 0.5 + 0.5 * sin(ply * 120.0 + 6.0 * fiber));
		bool blue = !across && mod(cell.x, 6.0) < 1.5;
		vec3 dye = blue ? vec3(0.12, 0.22, 0.66) : vec3(0.93, 0.89, 0.79);
		vec3 c = dye * (0.3 + 0.75 * bend * (0.45 + 0.55 * lift)) * (0.62 + 0.55 * strand) * (0.8 + 0.4 * fiber);
		s.plain = c;
		s.tint = dye;
		s.scatter = (0.25 + 0.75 * strand) * bend * (0.4 + 0.6 * lift);
		s.retard = (260.0 + 620.0 * fiber + 240.0 * bend) * (0.45 + 0.55 * lift);
		s.way = (across ? 0.0 : 1.5708) + 0.42 * u + 0.35;
	}
	for (int i = 0; i < 6; i++) { // Loose ends.
		vec2 h = hash2(vec2(float(i), 7.7));
		vec2 q = turned(h.x * 6.28) * (p - (h - 0.5) * 6.0);
		q.y += 0.3 * sin(q.x * 1.4 + h.y * 6.0) + 0.05 * sin(q.x * 6.0);
		float d = abs(q.y) - 0.011;
		float here = smoothstep(px, -px, d) * step(abs(q.x), 1.1);
		s.plain = mix(s.plain, vec3(0.96, 0.93, 0.85) * (0.5 + 0.5 * sqrt(max(1.0 - pow(q.y / 0.011, 2.0), 0.0))), here);
		s.scatter = max(s.scatter, here);
		s.retard = mix(s.retard, 330.0, here);
	}
	vec2 g = turned(-0.5) * p;
	g.y -= 0.35 + 0.22 * sin(g.x * 0.8);
	float hair = smoothstep(0.034 + px, 0.034 - px, abs(g.y));
	float bright = pow(max(1.0 - pow((g.y - 0.008) / 0.034, 2.0), 0.0), 3.0);
	float shingle = smoothstep(0.12, 0.0, fract(g.x * 7.0 + 0.6 * sin(g.y * 90.0)));
	s.plain = mix(s.plain, vec3(0.86, 0.55, 0.16) * (0.5 + 0.9 * bright) * (1.0 - 0.3 * shingle), hair);
	s.scatter = mix(s.scatter, 0.6 + 0.5 * bright, hair);
	s.tint = mix(s.tint, vec3(1.0, 0.66, 0.2), hair);
	s.retard = mix(s.retard, 700.0 - 260.0 * abs(g.y) / 0.034, hair);
	s.way = mix(s.way, 1.2, hair);
	return s;
}

// Bread yeast, budding. Every cell starts a smaller one, and the smaller one leaves home.
Seen yeast(vec2 p, float px) {
	Seen s;
	s.plain = vec3(0.92, 0.90, 0.82) - 0.05 * fbm(p * 3.0);
	s.scatter = 0.02;
	s.retard = 0.0;
	s.way = 0.0;
	s.tint = vec3(1.0, 0.86, 0.6);
	float pitch = 0.25;
	vec2 home = floor(p / pitch);
	for (int i = 0; i < 25; i++) {
		vec2 n = home + vec2(float(i % 5) - 2.0, float(i / 5) - 2.0);
		vec2 h = hash2(n + 6.6);
		if (h.x < 0.2 + 0.5 * smoothstep(0.35, 0.65, noise(n * 0.17 + 3.0))) {
			continue;
		}
		vec2 at = (n + 0.5 + 0.3 * (h - 0.5)) * pitch + 0.004 * vec2(sin(clock * 3.1 + h.x * 90.0), cos(clock * 2.7 + h.y * 90.0));
		float age = fract(clock * (0.022 + 0.018 * h.y) + h.x * 13.0);
		float grown = smoothstep(0.05, 0.72, age);
		float away = smoothstep(0.8, 1.0, age);
		float big = 0.05 + 0.014 * h.y;
		vec2 way = vec2(cos(h.y * 40.0), sin(h.y * 40.0));
		vec2 q = p - at;
		float mother = length((turned(h.x * 9.0) * q) * vec2(1.0, 1.16)) - big;
		float small = big * 0.78 * grown;
		vec2 b = q - way * (big * 0.96 + small * 0.92 + away * 0.05);
		float bud = length(b) - small;
		float shown = 1.0 - smoothstep(0.92, 1.0, age);
		if (small < 0.004) {
			bud = 9.0;
		}
		for (int which = 0; which < 2; which++) {
			float d = which == 0 ? mother : bud;
			float strong = which == 0 ? 1.0 : shown;
			vec2 v = which == 0 ? q : b;
			float size = which == 0 ? big : max(small, 0.004);
			float inside = smoothstep(px, -px, d) * strong;
			if (inside <= 0.0) {
				continue;
			}
			vec3 c = mix(vec3(0.84, 0.80, 0.62), vec3(0.95, 0.93, 0.82), smoothstep(-size, 0.0, d));
			c -= 0.2 * smoothstep(0.55, 0.8, noise(v * 210.0 + h * 30.0 + clock * 0.6));
			float store = length(v + way * size * 0.25) - size * 0.42;
			c = mix(c, vec3(0.93, 0.95, 0.90), smoothstep(px, -px, store) * 0.85);
			c *= 1.0 - 0.28 * smoothstep(0.005 + px, 0.0, abs(store));
			vec2 speck = v + way * size * 0.25 - size * 0.24 * vec2(sin(clock * 2.3 + h.x * 50.0), cos(clock * 1.9 + h.y * 50.0));
			c = mix(c, vec3(0.32, 0.26, 0.18), smoothstep(0.007, 0.004, length(speck)));
			c *= 1.0 - 0.62 * smoothstep(0.008 + px, 0.001, abs(d + 0.004));
			s.plain = mix(s.plain, c, inside);
			s.scatter = max(s.scatter, inside * (0.12 + smoothstep(0.009 + px, 0.0, abs(d + 0.003)) + 0.4 * smoothstep(0.6, 0.8, noise(v * 210.0 + h * 30.0 + clock * 0.6))));
			s.retard = max(s.retard, inside * 60.0 * smoothstep(0.009, 0.0, abs(d)));
			s.way = atan(v.y, v.x);
		}
	}
	return s;
}

// Vitamin C dried on the glass. Dull by lamplight.
Seen vitamin(vec2 p, float px) {
	Seen s;
	vec2 bent = p + 0.1 * vec2(fbm(p * 2.0), fbm(p * 2.0 + 9.0));
	vec4 fan = cells(bent * 0.52 + 3.0);
	vec2 middle = (fan.zw + 0.15 + 0.7 * hash2(fan.zw) - 3.0) / 0.52;
	vec2 q = bent - middle;
	float r = length(q), a = atan(q.y, q.x);
	float needles = fbm(vec2(a * 26.0, r * 1.6 + hash(fan.zw) * 9.0));
	float fine = noise(vec2(a * 160.0, r * 5.0));
	float ripple = 0.5 + 0.5 * sin(r * 21.0 + needles * 4.0);
	float seam = smoothstep(0.03 + px, 0.0, (fan.y - fan.x) * 0.9);
	s.plain = vec3(0.94, 0.92, 0.86) * (0.93 + 0.1 * needles - 0.06 * fine) * (1.0 - 0.25 * seam);
	s.scatter = 0.05 + 0.35 * seam + 0.4 * smoothstep(0.55, 0.8, needles) * (0.4 + 0.6 * fine);
	s.tint = vec3(1.0, 0.93, 0.78);
	s.retard = 180.0 + 640.0 * r + 420.0 * needles + 130.0 * ripple + 260.0 * hash(fan.zw + 5.0) + 60.0 * fine;
	s.way = a + 0.5 * (needles - 0.5) + clock * 0.03;
	return s;
}

// One hexagon of floor, seen from above.
float tiles(vec2 p) {
	vec2 cell = vec2(1.0, 1.7320508);
	vec2 a = mod(p, cell) - cell * 0.5, b = mod(p - cell * 0.5, cell) - cell * 0.5;
	vec2 near = abs(dot(a, a) < dot(b, b) ? a : b);
	return 0.5 - max(dot(near, vec2(0.5, 0.8660254)), near.x);
}

// The slide nobody labeled. The room is twelve meters by six and a half, here
// a tenth of a millimeter long, and somebody is at the microscope.
Seen unlabeled(vec2 p, float px) {
	Seen s;
	s.plain = vec3(0.90, 0.88, 0.80) - 0.04 * fbm(p * 2.0);
	s.scatter = 0.02;
	s.retard = 0.0;
	s.way = 0.0;
	s.tint = vec3(1.0, 0.85, 0.6);
	const float SMALL = 0.1; // Units for each meter.
	vec2 m = p / SMALL;
	float soft = px / SMALL;
	for (int inside_of = 0; inside_of < 2; inside_of++) { // And on that stage, another.
		float room = box(m, vec2(6.0, 3.25));
		if (room < 0.25) {
			vec3 c = vec3(0.93, 0.90, 0.82) * (0.86 + 0.14 * smoothstep(0.02, 0.05 + soft, tiles(m * 6.0) / 6.0 * 6.0));
			vec2 hexagon = floor(m * 3.0);
			c = mix(c, vec3(0.16, 0.26, 0.62), step(0.93, hash(hexagon)) * smoothstep(0.12, 0.08, length(fract(m * 3.0) - 0.5)) * 0.8);
			float shadow = 1.0;
			vec3 top = vec3(0.13, 0.15, 0.17);
			float benches = box(m - vec2(-1.7, -2.85), vec2(3.95, 0.33));
			benches = min(benches, box(m - vec2(0.2, -0.15), vec2(2.1, 0.6)));
			benches = min(benches, box(m - vec2(5.55, -1.45), vec2(0.33, 1.0)));
			benches = min(benches, box(m - vec2(5.55, 1.35), vec2(0.33, 1.1)));
			shadow *= 0.72 + 0.28 * smoothstep(0.0, 0.35, benches);
			c = mix(c * shadow, top, smoothstep(soft, -soft, benches));
			float thing = min(length(m - vec2(-1.2, -0.15)) - 0.27, box(m - vec2(1.7, -0.15), vec2(0.24, 0.17)));
			c = mix(c, vec3(0.90, 0.87, 0.78), smoothstep(soft, -soft, thing));
			vec2 jar = vec2(mod(m.x + 0.1, 0.34) - 0.17, m.y + 2.95);
			c = mix(c, hash(vec2(floor((m.x + 0.1) / 0.34), 2.0)) > 0.5 ? vec3(0.10, 0.22, 0.66) : vec3(0.55, 0.20, 0.12), smoothstep(0.1 + soft, 0.1 - soft, length(jar)) * step(abs(m.x + 1.7), 3.7));
			c = mix(c, vec3(0.94, 0.90, 0.78), smoothstep(soft, -soft, box(m - vec2(-0.9, 2.9), vec2(0.7, 0.28))));
			c = mix(c, vec3(0.32, 0.09, 0.07), smoothstep(soft, -soft, box(m - vec2(3.2, 2.7), vec2(0.36, 0.36)) - 0.05));
			// The microscope, its lamp, and whoever that is on the stool.
			vec2 at = m - vec2(5.42, -1.45);
			c = mix(c, vec3(0.72, 0.55, 0.24), smoothstep(soft, -soft, box(at - vec2(0.08, 0.0), vec2(0.12, 0.05)) - 0.01));
			c = mix(c, vec3(0.80, 0.90, 0.92), smoothstep(soft, -soft, box(at + vec2(0.0, 0.0), vec2(0.022, 0.05))));
			vec2 you = at + vec2(0.52 + 0.13 * awake, 0.0);
			c *= 1.0 - 0.4 * smoothstep(0.34, 0.12, length(you - vec2(-0.05, 0.05)));
			float shoulders = length((you) * vec2(1.5, 0.82)) - 0.19;
			c = mix(c, vec3(0.24, 0.29, 0.42), smoothstep(soft, -soft, shoulders));
			for (int hand = 0; hand < 2; hand++) {
				float side = float(hand) * 2.0 - 1.0;
				float arm = line(you, vec2(0.02, 0.17 * side), vec2(0.38 + 0.13 * awake, 0.09 * side + 0.02 * sin(clock * 0.8 + float(hand)))) - 0.04;
				c = mix(c, vec3(0.28, 0.33, 0.47), smoothstep(soft, -soft, arm));
			}
			vec2 head = you - vec2(0.14 - 0.16 * awake, 0.0);
			c = mix(c, vec3(0.24, 0.15, 0.09) * (0.8 + 0.5 * noise(head * 60.0)), smoothstep(soft, -soft, length(head) - 0.115));
			// When it leans back and looks up, there is a face, and two small points of light.
			vec2 face = head - vec2(0.03, 0.0);
			c = mix(c, vec3(0.85, 0.66, 0.52), smoothstep(soft, -soft, length(face * vec2(1.0, 1.15)) - 0.085) * awake);
			c = mix(c, vec3(0.08, 0.06, 0.06), smoothstep(0.014 + soft, 0.008, length(vec2(face.x - 0.022, abs(face.y) - 0.032))) * awake);
			float dusk = 0.16;
			float pools = exp(-pow(length(at + vec2(0.1, 0.3)) * 0.55, 2.0)) * 1.0 * lamp;
			pools += 0.75 * exp(-pow(length(m - vec2(0.2, -0.2)) * 0.42, 2.0)) + 0.6 * exp(-pow(length(m - vec2(-4.0, -1.5)) * 0.5, 2.0)) + 0.5 * exp(-pow(length(m - vec2(-0.6, 2.4)) * 0.6, 2.0));
			c *= mix(vec3(0.42, 0.52, 0.80) * dusk * 2.0, vec3(1.08, 0.92, 0.70), clamp(pools, 0.0, 1.2));
			c = mix(c, vec3(0.05, 0.05, 0.06), smoothstep(-soft, soft, room));
			float shape = smoothstep(0.25, 0.25 - soft * 2.0, room);
			s.plain = mix(s.plain, c, shape);
			s.scatter = mix(s.scatter, dot(c, vec3(0.4)), shape);
			s.tint = mix(s.tint, c / max(dot(c, vec3(0.33)), 0.05), shape);
			// Down the small microscope there is a small slide, and on that...
			vec2 again = at * 6.0 / 0.018;
			if (abs(again.x) < 6.6 && abs(again.y) < 3.6 && soft < 0.002) {
				m = again;
				soft = soft * 6.0 / 0.018;
				continue;
			}
		}
		break;
	}
	return s;
}

void fragment() {
	vec2 p = stage + (UV - 0.5) * field;
	float px = field * 0.0011;
	Seen s;
	if (slide == 0) {
		s = pond(p, px);
	} else if (slide == 1) {
		s = blood(p, px);
	} else if (slide == 2) {
		s = snow(p, px);
	} else if (slide == 3) {
		s = stamp(p, px);
	} else if (slide == 4) {
		s = butterfly(p, px);
	} else if (slide == 5) {
		s = crystals(p, px);
	} else if (slide == 6) {
		s = thread(p, px);
	} else if (slide == 7) {
		s = yeast(p, px);
	} else if (slide == 8) {
		s = vitamin(p, px);
	} else {
		s = unlabeled(p, px);
	}
	vec3 dark = vec3(0.008, 0.01, 0.016) + s.tint * clamp(s.scatter, 0.0, 1.3) * 0.95;
	float turn = sin(2.0 * s.way);
	vec3 crossed = vec3(0.006, 0.006, 0.01) + rainbow(s.retard) * (0.08 + 0.92 * turn * turn) * smoothstep(0.0, 60.0, s.retard) * 1.05;
	vec3 c = mix(s.plain, dark, clamp(lighting, 0.0, 1.0));
	c = mix(c, crossed, clamp(lighting - 1.0, 0.0, 1.0));
	COLOR = vec4(c, 1.0);
}
