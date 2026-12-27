shader_type canvas_item;
// What the museum's microscope sees. Each slide is drawn from arithmetic, in
// units of about a tenth of a millimeter, so it stays sharp at every power.

uniform int slide = 0;
uniform vec2 stage = vec2(0.0); // Middle of the view.
uniform float field = 2.0; // Width of the view.
uniform float clock = 0.0;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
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
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0) + 0.5)), f.x), f.y);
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

// A bump's direction as if its specimen had not been turned, so all are lit alike.
vec3 turned_light(vec3 normal, float h) {
	return vec3(turned(-h * 6.28) * normal.xy, normal.z);
}

// Distance to the two nearest points of a scattered set, and the nearest's name.
vec4 cells(vec2 p) {
	vec2 home = floor(p);
	vec4 best = vec4(9.0, 9.0, 0.0, 0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = floor(home + vec2(float(x), float(y)) + 0.5);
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

vec3 pond(vec2 p, float px) {
	vec3 c = mix(vec3(0.80, 0.86, 0.68), vec3(0.70, 0.79, 0.58), fbm(p * 1.3 + clock * 0.01));
	c -= 0.14 * smoothstep(0.62, 0.72, noise(p * 9.0)) * fbm(p * 30.0);
	// A thread of Spirogyra, with its green spirals.
	for (int k = 0; k < 2; k++) {
		vec2 q = turned(0.5 + float(k) * 1.9) * p - vec2(0.0, 0.9 - float(k) * 2.1);
		q.y += 0.12 * sin(q.x * 0.9 + float(k));
		float wide = 0.13;
		if (abs(q.y) < wide + 0.02) {
			float inside = smoothstep(wide, wide - px * 2.0, abs(q.y));
			float wall = smoothstep(0.018, 0.006, abs(abs(q.y) - wide)) + smoothstep(0.016, 0.004, abs(fract(q.x / 0.9) - 0.5) * 0.9);
			float green = 0.0;
			for (int s = 0; s < 2; s++) {
				green = max(green, smoothstep(0.035, 0.015, abs(q.y - wide * 0.78 * sin(q.x * 13.0 + float(s) * 3.14159))));
			}
			float beads = smoothstep(0.55, 0.8, noise(q * vec2(60.0, 60.0)));
			c = mix(c, vec3(0.76, 0.86, 0.62), inside * 0.6);
			c = mix(c, vec3(0.20, 0.50, 0.14) * (0.8 + 0.5 * beads), green * inside * 0.9);
			c = mix(c, vec3(0.30, 0.40, 0.22), clamp(wall, 0.0, 1.0) * 0.6);
		}
	}
	// Specks that dart about.
	vec2 tiny = p * 2.6;
	vec2 cell = floor(tiny);
	for (int i = 0; i < 9; i++) {
		vec2 n = floor(cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) + 0.5);
		vec2 h = hash2(n + 3.0);
		vec2 at = n + 0.5 + 0.42 * vec2(sin(clock * (0.7 + h.x) + h.y * 40.0), cos(clock * (0.9 + h.y) + h.x * 50.0));
		vec2 q = (tiny - at) * vec2(1.0, 1.5);
		c = mix(c, vec3(0.24, 0.42, 0.16), 0.75 * smoothstep(0.075, 0.055, length(q)) * step(0.45, h.x));
		c += vec3(0.5, 0.2, 0.1) * smoothstep(0.02, 0.01, length(q - vec2(0.025, 0.02))) * step(0.45, h.x);
	}
	// Paramecia.
	vec2 wide_cell = floor(p / 2.0);
	for (int i = 0; i < 9; i++) {
		vec2 n = floor(wide_cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) + 0.5);
		vec2 h = hash2(n * 1.7 + 0.31);
		if (h.x < 0.3) {
			continue;
		}
		float t = clock * (0.16 + 0.12 * h.y) + h.x * 30.0;
		vec2 at = (n + 0.5) * 2.0 + 0.95 * vec2(sin(t), sin(t * 1.31 + h.y * 9.0));
		vec2 way = normalize(vec2(cos(t), 1.31 * cos(t * 1.31 + h.y * 9.0)));
		vec2 q = vec2(dot(p - at, way), dot(p - at, vec2(-way.y, way.x)));
		q.y += 0.03 * sin(q.x * 7.0 + clock);
		float shape = length(q / vec2(0.42, 0.135 + 0.035 * q.x)) - 1.0;
		float hair = shape * 0.135;
		float cilia = smoothstep(0.05, 0.0, hair) * step(0.0, hair) * (0.4 + 0.6 * smoothstep(0.2, 0.7, sin(atan(q.y, q.x * 0.35) * 90.0 + clock * 22.0)));
		c = mix(c, vec3(0.42, 0.48, 0.36), cilia * 0.6);
		if (shape < 0.0) {
			vec3 flesh = mix(vec3(0.62, 0.68, 0.52), vec3(0.84, 0.86, 0.74), fbm(q * 26.0 + vec2(clock * 0.12, 0.0)));
			flesh = mix(flesh, vec3(0.36, 0.46, 0.22), smoothstep(0.62, 0.74, noise(q * 22.0 + h * 9.0 - vec2(clock * 0.1, 0.0))) * 0.75);
			flesh = mix(flesh, vec3(0.52, 0.55, 0.50), smoothstep(0.075, 0.06, length(q * vec2(0.8, 1.2) - vec2(0.01, 0.02)))); // Nucleus.
			for (int side = 0; side < 2; side++) { // Vacuoles that fill and empty.
				vec2 v = q - vec2(float(side) * 0.46 - 0.23, -0.01);
				float beat = 0.024 + 0.022 * abs(sin(clock * 0.9 + float(side) * 1.6 + h.y * 6.0));
				float star = 0.012 * cos(atan(v.y, v.x) * 7.0);
				flesh = mix(flesh, vec3(0.93, 0.96, 0.88), smoothstep(beat + 0.008, beat, length(v) - star));
			}
			flesh *= 0.75 + 0.35 * smoothstep(0.0, -0.22, shape);
			c = flesh;
		}
	}
	return c;
}

// One glass-shelled alga: a round one or a boat.
float diatom(vec2 q, float size, int kind, out float line) {
	line = 0.0;
	if (kind == 0) {
		float r = length(q) / size, a = atan(q.y, q.x);
		line = max(smoothstep(0.35, 0.8, sin(a * 48.0)) * step(0.34, r) * step(r, 0.88), smoothstep(0.45, 0.75, noise(q / size * 26.0)) * step(r, 0.32));
		line = max(line, smoothstep(0.035, 0.0, abs(r - 0.34)));
		return r;
	} else if (kind == 1) {
		vec2 b = abs(q) / size;
		float r = b.x * 0.62 + pow(max(b.y * 3.1, 0.0), 2.0) * (0.35 + 0.65 * b.x);
		line = smoothstep(0.1, 0.7, sin(q.x / size * 95.0)) * step(0.05, b.y);
		line = max(line, smoothstep(0.022, 0.008, b.y));
		return r;
	}
	float a = atan(q.y, q.x);
	float r = length(q) / size / (0.72 + 0.28 * cos(a * 3.0));
	vec2 h = q / size * 15.0;
	h.x += 0.5 * mod(floor(h.y), 2.0);
	line = smoothstep(0.42, 0.26, length(fract(h) - 0.5));
	return r;
}

vec3 diatoms(vec2 p, float px) {
	vec3 c = vec3(0.012, 0.016, 0.03);
	float r = length(p), a = atan(p.y, p.x) + 3.14159;
	for (int ring = 0; ring < 6; ring++) {
		float far = float(ring) * 0.52;
		float count = ring == 0 ? 1.0 : float(ring) * 8.0 - 2.0;
		float step_angle = 6.28318 / count;
		float which = floor(a / step_angle);
		float mid = (which + 0.5) * step_angle - 3.14159;
		vec2 q = ring == 0 ? p : turned(-mid) * p - vec2(far, 0.0);
		int kind = ring == 0 ? 0 : int(mod(float(ring) + mod(which, 2.0) * float(ring / 3), 3.0));
		float size = ring == 0 ? 0.24 : (kind == 1 ? 0.21 : 0.14);
		float line;
		float edge = diatom(q, size, kind, line);
		float soft = px / size * 1.5;
		vec3 tint = 0.55 + 0.45 * cos(6.28318 * (vec3(0.0, 0.33, 0.67) + float(ring) * 0.21 + 0.25 * q.x / size + hash(vec2(float(ring), 3.0)) + 0.08));
		tint = mix(tint, vec3(0.86, 0.90, 1.0), 0.45);
		float shell = smoothstep(1.0 + soft, 1.0 - soft, edge);
		float rim = smoothstep(0.16, 0.02, abs(edge - 0.94)) * shell;
		c += tint * (shell * 0.10 + rim * 0.8 + line * shell * 0.5);
	}
	c += vec3(0.5, 0.6, 0.8) * smoothstep(0.985, 1.0, noise(p * 40.0)) * 0.3;
	return c;
}

vec3 snow(vec2 p, float px) {
	vec3 c = mix(vec3(0.07, 0.13, 0.27), vec3(0.18, 0.29, 0.48), smoothstep(-3.0, 3.0, p.x + p.y));
	float a = atan(p.y, p.x), r = length(p);
	float part = 1.0471976;
	a = abs(mod(a, part) - part * 0.5);
	vec2 q = r * vec2(cos(a), sin(a)); // q.x runs along an arm.
	float d = q.y - 0.05 * (1.0 - q.x / 2.9);
	d = q.x > 2.8 ? length(q - vec2(2.8, 0.0)) : d;
	for (int i = 0; i < 9; i++) { // Side branches at 60 degrees, each with its own twigs.
		float at = 0.55 + float(i) * 0.26;
		float long = 0.95 * sin(3.14159 * (at / 2.95)) * (0.55 + 0.45 * hash(vec2(float(i), 5.0)));
		vec2 b = turned(-1.0471976) * (q - vec2(at, 0.0));
		float along = clamp(b.x, 0.0, long);
		d = min(d, length(b - vec2(along, 0.0)) - 0.032 * (1.0 - 0.6 * along / long));
		float twig = 0.13;
		float home = clamp(floor(b.x / twig) + 0.5, 0.5, max(0.5, floor(long / twig) - 0.5)) * twig;
		vec2 t = vec2(b.x - home, abs(b.y));
		vec2 tt = turned(-1.0471976) * t;
		float tl = 0.09 * (1.0 - home / long);
		d = min(d, length(tt - vec2(clamp(tt.x, 0.0, tl), 0.0)) - 0.011);
	}
	// The plate in the middle is a hexagon with rings.
	float hexagon = q.x - 0.62;
	d = min(d, hexagon);
	float ice = smoothstep(px, -px, d);
	float ridge = smoothstep(0.03, 0.0, abs(d + 0.012)) + 0.6 * smoothstep(0.02, 0.0, abs(abs(hexagon + 0.2) - 0.08)) * step(q.x, 0.62) + 0.5 * smoothstep(0.014, 0.0, q.y) * step(d, 0.0);
	c = mix(c, vec3(0.56, 0.70, 0.88) + 0.16 * fbm(p * 14.0), ice * 0.62);
	c += vec3(0.75, 0.85, 1.0) * ridge * ice * 0.65;
	c += vec3(0.3, 0.38, 0.5) * smoothstep(0.05, 0.0, abs(d)) * 0.35;
	// Bubbles caught in the ice.
	vec4 bubble = cells(p * 11.0);
	c += vec3(0.6) * smoothstep(0.05, 0.0, abs(bubble.x - 0.1)) * ice * step(0.86, hash(bubble.zw)) * 0.7;
	return c;
}

vec3 scales(vec2 p, float px) {
	vec3 c = vec3(0.02, 0.015, 0.03);
	p = turned(0.18) * p;
	vec2 pitch = vec2(0.34, 0.42);
	for (int back = 3; back >= 0; back--) { // Rows overlap like shingles.
		float row = floor(p.y / pitch.y) + float(back) - 1.0;
		float shift = 0.5 * mod(row, 2.0);
		float column = floor(p.x / pitch.x + shift);
		vec2 h = hash2(vec2(column, row));
		if (h.x > 0.985) {
			continue; // A few have come off.
		}
		vec2 at = vec2((column - shift + 0.5) * pitch.x + (h.x - 0.5) * 0.03, row * pitch.y);
		vec2 q = turned((h.y - 0.5) * 0.12) * (p - at);
		float wide = 0.165 * (0.92 + 0.08 * h.x);
		float top = -0.62 + 0.035 * cos(q.x / wide * 9.4) * step(abs(q.x), wide) + 0.16 * pow(abs(q.x) / wide, 5.0);
		float d = max(abs(q.x) - wide * (0.9 + 0.1 * smoothstep(0.2, -0.4, q.y)), max(top - q.y, q.y - 0.4));
		if (d < 0.0) {
			float turn = 0.5 + 0.5 * sin(clock * 0.35 + h.y * 1.2 + p.x * 0.5);
			vec3 blue = mix(vec3(0.03, 0.12, 0.62), vec3(0.12, 0.62, 1.0), turn * 0.75 + 0.25 * h.x);
			float rib = 0.5 + 0.5 * cos(q.x * 520.0);
			float cross_rib = 0.5 + 0.5 * cos(q.y * 900.0);
			float seen = clamp(1.0 - px * 160.0, 0.0, 1.0);
			c = blue * (0.55 + 0.5 * smoothstep(-0.6, -0.3, q.y) * 0.6 + 0.35 * mix(0.5, rib, seen));
			c += vec3(0.15, 0.4, 0.5) * rib * cross_rib * seen * 0.35;
			c *= 0.4 + 0.6 * smoothstep(0.0, -0.03, d);
			c += vec3(0.2, 0.35, 0.5) * smoothstep(0.012, 0.0, abs(d + 0.006)) * 0.5;
		}
	}
	return c;
}

vec3 onion(vec2 p, float px) {
	p.y += 0.05 * sin(p.x * 1.3);
	float row = floor(p.y / 0.36);
	float slide_by = hash(vec2(row, 2.0)) * 5.0;
	float long = 0.95 + 0.35 * hash(vec2(row, 7.0));
	float column = floor((p.x + slide_by) / long);
	vec2 h = hash2(vec2(column, row));
	vec2 q = vec2((fract((p.x + slide_by) / long) - 0.5) * long, (fract(p.y / 0.36) - 0.5) * 0.36);
	q.y += 0.02 * sin(q.x * 6.0 + h.x * 6.0);
	vec2 near = vec2(long * 0.5, 0.18) - abs(q);
	near.x -= abs(q.y) * 0.4 * (h.y - 0.2);
	float wall = min(near.x, near.y);
	vec3 c = mix(vec3(0.93, 0.83, 0.90), vec3(0.88, 0.74, 0.86), fbm(p * 6.0) * 0.8 + 0.2 * h.x);
	c = mix(c, vec3(0.45, 0.14, 0.44), smoothstep(0.016, 0.005, wall) * 0.9);
	c = mix(c, vec3(0.80, 0.60, 0.79), smoothstep(0.006, 0.0, abs(wall - 0.022)) * 0.5);
	// The living layer, streaming slowly round the edge.
	float edge = smoothstep(0.06, 0.03, wall) * step(0.02, wall);
	float along = abs(near.x) < abs(near.y) ? q.y * sign(q.x) : -q.x * sign(q.y);
	float grain = smoothstep(0.62, 0.8, noise(vec2(along * 46.0 - clock * 1.1, wall * 60.0 + h.x * 20.0)));
	c = mix(c, vec3(0.62, 0.32, 0.60), edge * (0.15 + 0.6 * grain));
	vec2 core = q - vec2((h.x - 0.5) * long * 0.55, (h.y > 0.5 ? 1.0 : -1.0) * 0.085);
	float nucleus = length(core * vec2(0.8, 1.0));
	c = mix(c, vec3(0.42, 0.12, 0.46) * (0.8 + 0.5 * noise(core * 160.0)), smoothstep(0.058, 0.05, nucleus) * 0.92);
	c = mix(c, vec3(0.24, 0.05, 0.30), smoothstep(0.015, 0.011, length(core - vec2(0.018, 0.01))));
	c = mix(c, vec3(0.24, 0.05, 0.30), smoothstep(0.012, 0.009, length(core + vec2(0.02, 0.008))));
	return c;
}

vec3 forams(vec2 p, float px) {
	vec3 c = vec3(0.02, 0.022, 0.028) + 0.03 * fbm(p * 5.0);
	vec4 sand = cells(p * 5.0);
	c = mix(c, vec3(0.34, 0.30, 0.24) * (0.6 + 0.6 * hash(sand.zw)) * (1.1 - sand.x * 1.6), smoothstep(0.05, 0.12, sand.y - sand.x) * step(0.72, hash(sand.zw + 2.0)));
	vec2 home = floor(p / 1.15);
	for (int i = 0; i < 9; i++) {
		vec2 n = floor(home + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) + 0.5);
		vec2 h = hash2(n + 0.7);
		if (h.x < 0.18) {
			continue;
		}
		vec2 q = turned(h.y * 6.28) * (p - (n + 0.3 + 0.4 * h) * 1.15);
		float size = 0.7 + 0.45 * h.y;
		int form = int(h.x * 97.0) % 3;
		vec3 shell = mix(vec3(0.95, 0.90, 0.80), vec3(0.86, 0.72, 0.58), hash(n + 5.0));
		for (int k = 0; k < 11; k++) { // Chambers, each larger than the last.
			float grow = pow(1.17, float(k));
			vec2 at;
			float r;
			if (form == 0) {
				float a = float(k) * 0.78;
				at = 0.052 * grow * vec2(cos(a), sin(a));
				r = 0.042 * grow;
			} else if (form == 1) {
				at = vec2(-0.32 + 0.058 * float(k), (float(k % 2) - 0.5) * 0.075 * (0.4 + 0.08 * float(k)));
				r = 0.026 + 0.0065 * float(k);
			} else {
				float a = float(k) * 2.2;
				at = 0.03 * grow * vec2(cos(a), sin(a));
				r = 0.05 * grow;
			}
			vec2 v = (q - at * size) / (r * size);
			float d = dot(v, v);
			if (d < 1.0) {
				vec3 normal = vec3(v, sqrt(1.0 - d));
				float light = clamp(dot(turned_light(normal, h.y), vec3(-0.5, 0.62, 0.6)), 0.0, 1.0);
				float pores = smoothstep(0.34, 0.18, cells(v * 7.0 + h * 9.0).x) * clamp(1.2 - px * 60.0, 0.0, 1.0);
				c = shell * (0.10 + 0.85 * light) * (1.0 - 0.5 * pores) * (0.55 + 0.45 * smoothstep(1.0, 0.82, d));
			}
		}
	}
	return c;
}

vec3 dust(vec2 p, float px) {
	vec3 c = vec3(0.055, 0.06, 0.075) + 0.03 * fbm(p * 3.0);
	// Threads from coats and carpets.
	for (int i = 0; i < 9; i++) {
		vec2 h = hash2(vec2(float(i), 4.4));
		vec2 q = turned(h.x * 6.28) * (p - (h - 0.5) * 7.0);
		q.y += 0.35 * sin(q.x * (0.7 + h.y)) + 0.08 * sin(q.x * 3.1 + h.x * 9.0);
		float wide = 0.018 + 0.02 * h.y;
		float d = abs(q.y) - wide;
		vec3 tint = i % 3 == 0 ? vec3(0.24, 0.36, 0.60) : (i % 3 == 1 ? vec3(0.56, 0.18, 0.16) : vec3(0.62, 0.58, 0.48));
		c = mix(c, tint * (0.35 + 0.75 * sqrt(max(0.0, 1.0 - pow(q.y / wide, 2.0)))) * (0.8 + 0.3 * noise(vec2(q.x * 12.0, q.y * 260.0))), smoothstep(px, -px, d) * step(abs(q.x), 2.6));
	}
	// Specks. Look closely.
	vec4 speck = cells(p * 3.1);
	vec2 h = hash2(speck.zw + 8.0);
	vec2 at = (speck.zw + 0.15 + 0.7 * hash2(speck.zw)) / 3.1;
	if (h.x > 0.42) {
		vec2 q = turned((h.y - 0.5) * 0.7) * (p - at);
		vec2 half_size = vec2(0.03 + 0.032 * h.y, 0.055 + 0.075 * h.x * h.y);
		vec2 near = half_size - abs(q);
		float stepped = q.y < -half_size.y * 0.55 ? 0.45 : 1.0; // They narrow toward the top.
		float inside = min(half_size.x * stepped - abs(q.x), near.y);
		vec3 grain = vec3(0.20, 0.19, 0.18) * (0.7 + 0.6 * h.y) * (0.75 + 0.5 * noise(q * 60.0));
		c = mix(c, grain, smoothstep(-px, px, inside));
		vec2 pitch = vec2(0.0078, 0.0105);
		vec2 room = floor(q / pitch);
		vec2 pane = abs(fract(q / pitch) - 0.5);
		float glass = smoothstep(0.34, 0.28, pane.x) * smoothstep(0.36, 0.30, pane.y) * step(0.004, inside);
		float seen = smoothstep(0.0032, 0.0012, px);
		vec2 who = hash2(room + speck.zw * 31.0);
		float lit = step(0.72, who.x) * step(0.12, fract(who.y * 7.0 + clock * 0.02)); // Now and then one goes out.
		vec3 lamp = mix(vec3(1.0, 0.76, 0.42), vec3(0.85, 0.92, 1.0), step(0.8, who.y));
		c = mix(c, vec3(0.05, 0.06, 0.08), glass * seen * 0.8);
		c += lamp * glass * lit * seen * 0.95;
	}
	return c;
}

void fragment() {
	vec2 p = stage + (UV - 0.5) * field;
	float px = field * 0.0012;
	vec3 c;
	if (slide == 0) {
		c = pond(p, px);
	} else if (slide == 1) {
		c = diatoms(p, px);
	} else if (slide == 2) {
		c = snow(p, px);
	} else if (slide == 3) {
		c = scales(p, px);
	} else if (slide == 4) {
		c = onion(p, px);
	} else if (slide == 5) {
		c = forams(p, px);
	} else {
		c = dust(p, px);
	}
	COLOR = vec4(c, 1.0);
}
