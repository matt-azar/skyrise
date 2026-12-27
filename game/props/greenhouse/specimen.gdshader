shader_type canvas_item;
// What lies on a glass slide. Lengths are in micrometers, so every
// magnification shows the same specimen and only finds more in it.

uniform int slide = 0;
uniform vec2 pan = vec2(0.0);
// Micrometers across the picture: 1600, 640 or 160.
uniform float field = 1600.0;
uniform float seconds = 0.0;
// Windows that went out: x and y of the window, then how dark it is.
uniform vec3 dark[32];

const vec3 BRIGHT = vec3(0.95, 0.95, 0.89);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.03 + 7.1) * 0.3 + noise(p * 4.1 + 3.7) * 0.15;
}

mat2 spin(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

// Cells of about one size packed side by side. Gives the distance to the wall,
// how near the middle, and the cell's own number.
vec4 cells(vec2 p, float loose, vec2 size) {
	vec2 home = floor(p);
	vec2 near = vec2(0.0);
	vec2 to_near = vec2(9.0);
	float best = 99.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = floor(home + vec2(float(x), float(y)) + 0.5);
			vec2 way = cell + 0.5 + (hash2(cell) - 0.5) * loose - p;
			if (dot(way, way) < best) {
				best = dot(way, way);
				near = cell;
				to_near = way;
			}
		}
	}
	float wall = 9999.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 cell = floor(near + vec2(float(x), float(y)) + 0.5);
			vec2 way = cell + 0.5 + (hash2(cell) - 0.5) * loose - p;
			vec2 between = way - to_near;
			if (dot(between, between) > 0.0001) {
				vec2 out_way = normalize(between);
				wall = min(wall, dot(0.5 * (way + to_near), out_way) / length(out_way / size));
			}
		}
	}
	return vec4(wall, sqrt(best), near);
}

float cover(float d, float soft) {
	return smoothstep(soft, -soft, d);
}

// Small round grains that jostle a little.
float grains(vec2 p, float size, float radius, float soft, float speed) {
	vec2 cell = floor(p / size);
	float best = 99.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = floor(cell + vec2(float(x), float(y)) + 0.5);
			vec2 h = hash2(c);
			vec2 at = c + 0.5 + (h - 0.5) * 0.6 + 0.16 * vec2(sin(seconds * speed + h.x * 40.0), cos(seconds * speed * 0.8 + h.y * 40.0));
			best = min(best, length((p / size - at) * vec2(1.0, 1.15 + h.x * 0.3)) * size - radius * (0.75 + 0.5 * h.y));
		}
	}
	return cover(best, soft);
}

vec3 onion(vec2 p, float px) {
	vec2 q = (p + vec2(cloud(p / 300.0), cloud(p / 260.0 + 9.0)) * 34.0) * spin(0.14);
	vec4 cell = cells(q / vec2(270.0, 78.0) + vec2(0.0, 0.3), 0.75, vec2(270.0, 78.0));
	float wall = cell.x;
	float own = hash(cell.zw);
	vec3 color = mix(vec3(0.95, 0.87, 0.66), vec3(0.93, 0.79, 0.5), own * 0.6 + 0.4 * cloud(p / 60.0));
	float lining = smoothstep(17.0, 3.0, wall);
	color *= 1.0 - lining * 0.16 * (0.6 + 0.8 * noise(p / 3.0));
	vec2 grain_way = vec2(seconds * (own > 0.5 ? 2.2 : -2.2), 0.0);
	color *= 1.0 - 0.3 * lining * grains(q + grain_way, 7.0, 0.9, px + 0.4, 0.7);
	// The nucleus sits against a wall.
	vec2 seed = cell.zw + 0.5 + (hash2(cell.zw) - 0.5) * 0.75;
	vec2 at = q - (seed - vec2(0.0, 0.3)) * vec2(270.0, 78.0) - (hash2(cell.wz + 5.0) - 0.5) * vec2(110.0, 26.0);
	float body = length(at * vec2(0.85, 1.05)) - 11.0;
	color = mix(color, vec3(0.62, 0.36, 0.12) * (0.85 + 0.3 * noise(at / 2.2)), cover(body, px + 0.8) * 0.85);
	color = mix(color, vec3(0.36, 0.17, 0.05), cover(length(at - vec2(3.0, -2.0)) - 2.6, px + 0.5) * 0.8);
	color = mix(color, vec3(0.46, 0.27, 0.09), cover(wall - 2.6, px + 0.4) * 0.9);
	return mix(color, vec3(0.86, 0.7, 0.4), cover(wall - 0.8, px * 0.7 + 0.2) * 0.8 * step(px, 0.6));
}

vec3 stomata(vec2 p, float px) {
	vec2 q = p + vec2(sin(p.y / 13.0) + sin(p.y / 29.0), sin(p.x / 15.0) + sin(p.x / 23.0)) * 4.5;
	vec4 cell = cells(q / 96.0, 0.8, vec2(96.0));
	float wall = cell.x;
	vec3 color = mix(vec3(0.8, 0.88, 0.7), vec3(0.72, 0.83, 0.64), hash(cell.zw)) * (0.95 + 0.08 * cloud(p / 24.0));
	color *= 1.0 - 0.09 * smoothstep(16.0, 2.0, wall);
	color = mix(color, vec3(0.36, 0.5, 0.3), cover(wall - 1.9, px + 0.5) * 0.8);
	vec2 grid = vec2(170.0, 150.0);
	vec2 home = floor(p / grid);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = floor(home + vec2(float(x), float(y)) + 0.5);
			vec2 h = hash2(c + 3.0);
			vec2 s = (p - (c + 0.5 + (h - 0.5) * 0.62) * grid) * spin(0.5 * (h.x - 0.5) + 0.25);
			if (abs(s.x) > 46.0 || abs(s.y) > 46.0) {
				continue;
			}
			// Each breathes in its own time, over about twenty seconds.
			float open = smoothstep(-0.55, 0.75, sin(seconds * 0.31 + h.y * 6.28));
			float outer = (length(s / vec2(18.0 + open * 3.0, 27.0)) - 1.0) * 18.0;
			float slit = (0.7 + open * 6.5) * max(1.0 - s.y * s.y / 330.0, 0.0);
			float pore = abs(s.x) - slit;
			pore = abs(s.y) > 18.0 ? 9.0 : pore;
			color = mix(color, vec3(0.66, 0.79, 0.56), cover(outer - 7.0, 3.0) * 0.6);
			vec3 guard = mix(vec3(0.56, 0.74, 0.42), vec3(0.47, 0.67, 0.35), noise(s / 5.0));
			float beads = grains(s + 40.0 * h, 6.6, 2.5, px + 0.4, 0.4) * smoothstep(1.0, 3.5, pore) * smoothstep(-1.0, -4.0, outer);
			guard = mix(guard, vec3(0.13, 0.4, 0.12), beads * 0.9);
			color = mix(color, guard, cover(outer, px + 0.5));
			color = mix(color, vec3(0.2, 0.36, 0.17), cover(abs(outer) - 1.0, px + 0.4) * 0.85);
			float seam = abs(s.x) - 0.5 + step(abs(s.y), 18.0) * 9.0;
			color = mix(color, vec3(0.2, 0.36, 0.17), cover(seam, px + 0.4) * cover(outer, px) * 0.8);
			color = mix(color, vec3(0.16, 0.3, 0.13), cover(pore - 1.6, px + 0.4));
			color = mix(color, mix(vec3(0.3, 0.42, 0.25), BRIGHT, open), cover(pore, px + 0.3));
		}
	}
	return color;
}

vec3 moss(vec2 p, float px) {
	vec2 q = p * spin(-0.35);
	// A pointed leaf with fine teeth, and another lying under it.
	vec3 color = BRIGHT * vec3(0.97, 1.0, 0.95);
	for (int layer = 0; layer < 2; layer++) {
		vec2 r = layer == 0 ? (p - vec2(280.0, -160.0)) * spin(0.95) : q;
		float half_wide = 330.0 * pow(max(1.0 - pow(abs(r.x + 150.0) / 1150.0, 2.0), 0.0), 0.7);
		float teeth = 9.0 * abs(fract(r.x / 46.0) - 0.3);
		float edge = abs(r.y) - half_wide - teeth;
		vec4 cell = cells((r * spin(sign(r.y) * 0.12) + vec2(0.0, 3.0 * sin(r.x / 60.0))) / vec2(64.0, 27.0), 0.55, vec2(64.0, 27.0));
		float wall = cell.x;
		float own = hash(cell.zw);
		vec3 leaf = mix(vec3(0.72, 0.85, 0.5), vec3(0.64, 0.8, 0.42), own);
		float beads = grains(r + vec2(seconds * (own - 0.5) * 1.6, 0.0), 8.4, 3.1, px + 0.5, 0.25 + own * 0.3) * smoothstep(1.5, 5.0, wall);
		vec3 bead = mix(vec3(0.2, 0.5, 0.12), vec3(0.3, 0.6, 0.18), noise(r / 2.0));
		leaf = mix(leaf, bead, beads * 0.92);
		leaf = mix(leaf, vec3(0.38, 0.52, 0.2), cover(wall - 1.7, px + 0.5) * 0.85);
		float rib = abs(r.y) - 17.0 * smoothstep(1050.0, -900.0, r.x);
		vec3 rib_color = vec3(0.45, 0.5, 0.2) * (0.85 + 0.3 * noise(r / vec2(70.0, 4.0)));
		leaf = mix(leaf, rib_color, cover(rib, 5.0) * 0.85);
		leaf = mix(leaf, vec3(0.36, 0.45, 0.16), cover(abs(edge + 1.5) - 1.6, px + 0.6) * 0.7);
		color = mix(color, color * leaf * (layer == 0 ? 1.12 : 1.0), cover(edge, px + 1.0));
	}
	return color;
}

vec3 pollen(vec2 p, float px) {
	vec3 color = BRIGHT * vec3(1.0, 0.98, 0.95) * (0.98 + 0.03 * cloud(p / 200.0));
	vec2 grid = vec2(118.0);
	vec2 home = floor(p / grid);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = floor(home + vec2(float(x), float(y)) + 0.5);
			vec2 h = hash2(c + 11.0);
			float kind = hash(c + 27.0);
			if (kind < 0.14) {
				continue;
			}
			vec2 s = (p - (c + 0.5 + (h - 0.5) * 0.7) * grid) * spin(h.x * 6.28 + 0.03 * sin(seconds * 0.4 + h.y * 9.0));
			float angle = atan(s.y, s.x);
			float far = length(s);
			float soft = px + 0.4 + h.y * 1.2 * step(px, 0.4);
			float radius = 34.0;
			vec3 paint = vec3(0.9, 0.62, 0.16);
			float d = far - radius;
			float marks = 0.0;
			if (kind < 0.42) { // Mallow: a ball of spines.
				d = far - 29.0 - 9.0 * pow(abs(cos(angle * 11.0)), 5.0);
				vec2 ball = s / 30.0;
				vec2 wrap = ball / sqrt(max(1.0 - dot(ball, ball), 0.12));
				marks = 1.0 - smoothstep(0.12, 0.3, length(fract(wrap * 2.4) - 0.5));
				radius = 29.0;
			} else if (kind < 0.62) { // Evening primrose: a rounded triangle.
				paint = vec3(0.86, 0.5, 0.5);
				d = far - 27.0 - 7.0 * cos(angle * 3.0);
				marks = smoothstep(4.0, 1.0, abs(far - 16.0 - 5.0 * cos(angle * 3.0))) * 0.7;
				radius = 29.0;
			} else if (kind < 0.86) { // Lily: a netted grain, one with a tube.
				paint = vec3(0.8, 0.58, 0.24);
				d = (length(s / vec2(1.55, 0.92)) - 27.0);
				radius = 34.0;
				vec4 net = cells(s / 6.5, 0.6, vec2(1.0));
				marks = 1.0 - smoothstep(0.05, 0.2, net.x);
				marks = max(marks, smoothstep(3.0, 1.0, abs(s.y) - 1.0));
				if (kind > 0.7) {
					float grown = 60.0 + 34.0 * sin(seconds * 0.06 + h.x * 6.0);
					vec2 t = s - vec2(38.0, 0.0);
					float tube = max(abs(t.y - 7.0 * sin(t.x / 17.0)) - 5.0, t.x - grown);
					tube = max(tube, -t.x - 4.0);
					color = mix(color, vec3(0.92, 0.82, 0.6), cover(tube, soft) * 0.8);
					color = mix(color, vec3(0.5, 0.36, 0.16), cover(abs(tube) - 0.6, soft) * 0.6);
				}
			} else { // Pine: a grain with two air sacs.
				paint = vec3(0.84, 0.72, 0.4);
				float sacs = length(vec2(abs(s.x) - 27.0, s.y - 9.0)) - 17.0;
				d = min(length(s / vec2(1.2, 0.85)) - 23.0, sacs);
				marks = cover(sacs, 1.0) * (0.35 + 0.4 * noise(s / 2.5));
				radius = 34.0;
			}
			float bulge = sqrt(max(1.0 - pow(far / (radius * 1.25), 2.0), 0.0));
			vec3 body = paint * (0.52 + 0.55 * bulge) * (1.0 - 0.4 * marks);
			body += vec3(0.12) * smoothstep(12.0, 0.0, length(s - vec2(-8.0, -9.0)));
			color *= 1.0 - 0.22 * smoothstep(9.0, 0.0, d);
			color = mix(color, body, cover(d, soft));
			color = mix(color, paint * 0.35, cover(abs(d + 0.8) - 0.9, soft) * 0.75);
		}
	}
	return color;
}

vec2 swim(float i, float t) {
	float a = i * 2.4;
	return vec2(sin(t * 0.17 + a) * 420.0 + sin(t * 0.31 + a * 3.0) * 210.0, cos(t * 0.13 + a * 1.7) * 400.0 + sin(t * 0.37 + a * 2.0) * 190.0);
}

vec3 pond(vec2 p, float px) {
	vec3 color = BRIGHT * vec3(0.93, 0.99, 0.93) * (0.96 + 0.06 * cloud(p / 160.0 + seconds * 0.01));
	float specks = grains(p + vec2(seconds * 2.0, 0.0), 41.0, 1.5, px + 0.6, 0.5);
	color *= 1.0 - 0.45 * specks;
	// Threads of water-silk, with a green ribbon wound inside each cell.
	for (int i = 0; i < 4; i++) {
		float n = float(i);
		vec2 r = (p - vec2(70.0 * n, -420.0 + 270.0 * n)) * spin(0.35 - 0.5 * n);
		r.y += 26.0 * sin(r.x / 210.0 + n * 2.0 + seconds * 0.05);
		float edge = abs(r.y) - 19.0;
		float joint = abs(fract(r.x / 125.0) - 0.5) * 125.0;
		float ribbon = abs(r.y - 13.5 * sin(r.x / 9.5)) - 4.2;
		ribbon = min(ribbon, abs(r.y - 13.5 * sin(r.x / 9.5 + 3.0)) - 3.2);
		vec3 thread = mix(vec3(0.8, 0.93, 0.7), vec3(0.24, 0.55, 0.15), cover(ribbon, px + 1.2) * step(4.0, 62.5 - joint));
		thread = mix(thread, vec3(0.3, 0.45, 0.2), cover(62.5 - joint - 1.2, px + 0.5));
		color = mix(color, thread, cover(edge, px + 0.6) * 0.9);
		color = mix(color, vec3(0.27, 0.42, 0.2), cover(abs(edge) - 1.1, px + 0.5) * 0.8);
	}
	// A turning ball of green cells with younger ones inside it.
	vec2 v = p - vec2(250.0 + 90.0 * sin(seconds * 0.05), -170.0 + 70.0 * cos(seconds * 0.063));
	float ball = length(v) - 150.0;
	if (ball < 8.0) {
		color = mix(color, color * vec3(0.8, 0.95, 0.72), cover(ball, px + 1.0));
		vec2 disc = v / 151.0;
		float high = sqrt(max(1.0 - dot(disc, disc), 0.0));
		float dots = 0.0;
		for (int side = 0; side < 2; side++) {
			vec3 on = vec3(disc, side == 0 ? high : -high);
			on.yz = on.yz * spin(0.4);
			float turn = atan(on.z, on.x) + seconds * 0.16;
			vec2 map = vec2(turn * 6.366, asin(clamp(on.y, -0.999, 0.999)) * 7.0);
			vec2 near = fract(map) - 0.5;
			near.x *= max(sqrt(1.0 - on.y * on.y), 0.2);
			dots = max(dots, (side == 0 ? 1.0 : 0.45) * smoothstep(0.24, 0.12, length(near)));
		}
		color = mix(color, vec3(0.2, 0.5, 0.12), dots * 0.9 * cover(ball, px));
		for (int i = 0; i < 4; i++) {
			float a = float(i) * 1.7 + seconds * 0.09;
			vec2 at = v - vec2(cos(a) * 72.0, sin(a) * 55.0);
			float young = length(at) - 26.0 - 4.0 * float(i % 3);
			float speck = 0.75 + 0.35 * grains(at + 90.0 * float(i), 8.0, 2.6, px + 0.5, 0.1);
			color = mix(color, vec3(0.3, 0.58, 0.18) / speck, cover(young, px + 1.0) * 0.85);
		}
		color = mix(color, vec3(0.35, 0.55, 0.3), cover(abs(ball) - 1.2, px + 0.6) * 0.6);
	}
	// Slipper animals, rolling as they go.
	for (int i = 0; i < 7; i++) {
		float n = float(i) + 1.0;
		float t = seconds * (0.8 + 0.06 * n);
		vec2 at = swim(n, t);
		vec2 way = normalize(swim(n, t + 0.05) - at);
		vec2 s = p - at;
		if (dot(s, s) > 14400.0) {
			continue;
		}
		s = vec2(dot(s, way), dot(s, vec2(-way.y, way.x)));
		s.y += 5.0 * sin(s.x / 40.0 + t * 2.0);
		float size = 0.85 + 0.05 * n;
		s /= size;
		float along = s.x / 92.0;
		float half_wide = 25.0 * sqrt(max(1.0 - along * along, 0.0)) * (1.0 - 0.22 * along);
		float d = (abs(s.y) - half_wide) * (abs(along) < 0.97 ? 0.9 : 1.0);
		if (abs(along) >= 1.0) {
			d = max(length(vec2(abs(s.x) - 92.0, s.y)), 0.5);
		}
		float soft = px + 0.6;
		float hairs = step(0.0, d) * smoothstep(8.0, 1.0, d) * (0.4 + 0.6 * step(0.0, sin(s.x * 1.9 + d * 0.5 * sin(s.x / 11.0 - t * 14.0))));
		color *= 1.0 - 0.32 * hairs * smoothstep(0.9, 0.3, px);
		vec3 body = mix(vec3(0.84, 0.86, 0.72), vec3(0.72, 0.76, 0.58), noise(s / 7.0 + n));
		body = mix(body, vec3(0.55, 0.56, 0.36), grains(s + vec2(t * 5.0, 0.0), 10.0, 3.0, soft, 0.9) * 0.6);
		float groove = length((s - vec2(12.0, 9.0 * sin(t * 1.3))) / vec2(30.0, 7.0)) - 1.0;
		body *= 1.0 - 0.22 * cover(groove, 0.35);
		body = mix(body, vec3(0.6, 0.57, 0.48), cover(length((s - vec2(-8.0, -5.0)) / vec2(1.5, 1.0)) - 9.0, soft) * 0.7);
		for (int e = 0; e < 2; e++) { // The two pumps that fill and empty.
			vec2 star = s - vec2(e == 0 ? 52.0 : -55.0, 3.0);
			float beat = fract(t * 0.23 + 0.5 * float(e) + n * 0.3);
			float fill = beat < 0.85 ? 2.0 + 7.0 * beat : 7.0 * (1.0 - beat) / 0.15;
			body = mix(body, vec3(0.95, 0.97, 0.9), cover(length(star) - fill, soft));
			body = mix(body, vec3(0.45, 0.47, 0.35), cover(abs(length(star) - fill) - 0.5, soft) * 0.6);
		}
		color = mix(color, body, cover(d, soft) * 0.93);
		color = mix(color, vec3(0.3, 0.33, 0.22), cover(abs(d) - 0.9, soft) * 0.8);
	}
	return color;
}

vec3 opal(float t) {
	return mix(vec3(0.55, 0.78, 0.86), mix(vec3(0.95, 0.88, 0.62), vec3(0.86, 0.6, 0.72), smoothstep(0.55, 1.0, t)), smoothstep(0.1, 0.6, t));
}

// One long diatom, pointed at both ends.
vec4 boat(vec2 s, float half_long, float half_wide, float tone, float px) {
	float along = s.x / half_long;
	float d = abs(s.y) - half_wide * (1.0 - along * along);
	d = abs(along) < 1.0 ? d * 0.95 : length(vec2(abs(s.x) - half_long, s.y));
	float lines = 0.5 + 0.5 * sin((s.x - abs(s.y) * 0.25 * sign(s.x)) * 2.1);
	lines = mix(lines, 0.5, smoothstep(0.5, 1.3, px));
	float rib = smoothstep(2.6, 1.0, abs(s.y));
	float knot = smoothstep(5.0, 2.0, length(s));
	vec3 glass = opal(tone + 0.25 * abs(s.y) / half_wide) * (0.28 + 0.42 * lines) * (1.0 - 0.6 * rib) + vec3(0.8) * max(knot, rib * smoothstep(1.2, 0.4, abs(s.y)));
	glass += opal(tone) * smoothstep(3.0, 0.4, abs(d + 1.4)) * 0.9;
	return vec4(glass, cover(d, px + 0.4));
}

vec4 wheel(vec2 s, float radius, float spokes, float tone, float px) {
	float far = length(s);
	float angle = atan(s.y, s.x);
	float d = far - radius;
	float ray = 0.5 + 0.5 * cos(angle * spokes);
	vec4 net = cells(s / (radius * 0.085), 0.35, vec2(1.0));
	float holes = mix(smoothstep(0.08, 0.3, net.x), 0.5, smoothstep(0.6, 2.4, px * 60.0 / radius));
	vec3 glass = opal(tone + 0.35 * far / radius) * (0.22 + 0.5 * holes) * (0.75 + 0.4 * ray);
	glass += opal(tone + 0.4) * (smoothstep(3.0, 0.6, abs(d + 2.0)) + 0.6 * smoothstep(2.0, 0.5, abs(far - radius * 0.62)) + 0.6 * smoothstep(2.0, 0.5, abs(far - radius * 0.2)));
	return vec4(glass, cover(d, px + 0.4));
}

vec4 corner(vec2 s, float size, float tone, float px) {
	float angle = atan(s.y, s.x);
	float d = length(s) - size * (0.82 + 0.2 * cos(angle * 3.0));
	vec4 net = cells(s / 5.2, 0.3, vec2(1.0));
	vec3 glass = opal(tone + length(s) / size * 0.4) * (0.25 + 0.55 * mix(smoothstep(0.05, 0.3, net.x), 0.5, smoothstep(0.5, 2.0, px)));
	glass += opal(tone + 0.3) * smoothstep(2.6, 0.5, abs(d + 1.4));
	return vec4(glass, cover(d, px + 0.4));
}

// A Victorian party piece: diatoms laid out by hand, one by one.
vec3 diatoms(vec2 p, float px) {
	vec3 color = vec3(0.012, 0.018, 0.03) + 0.02 * cloud(p / 300.0);
	float far = length(p);
	float angle = atan(p.y, p.x);
	vec4 one = wheel(p, 92.0, 24.0, 0.2, px);
	color = mix(color, one.rgb, one.a);
	// Ring: count, distance, kind, size.
	vec4 rings[7] = vec4[7](vec4(12.0, 172.0, 0.0, 62.0), vec4(24.0, 262.0, 2.0, 21.0), vec4(16.0, 352.0, 0.0, 54.0),
			vec4(16.0, 330.0, 1.0, 24.0), vec4(40.0, 440.0, 2.0, 22.0), vec4(32.0, 545.0, 0.0, 74.0), vec4(24.0, 665.0, 1.0, 40.0));
	for (int i = 0; i < 7; i++) {
		vec4 ring = rings[i];
		if (abs(far - ring.y) > ring.w * 1.3 + 4.0) {
			continue;
		}
		float step_angle = 6.28318 / ring.x;
		float shift = i == 3 ? 0.5 : 0.0;
		float n = floor(angle / step_angle + 0.5 + shift);
		float turn = (n - shift) * step_angle;
		vec2 s = (p - ring.y * vec2(cos(turn), sin(turn))) * spin(turn);
		s = s * spin((hash(vec2(n, float(i))) - 0.5) * 0.07); // Laid by hand.
		float tone = fract(float(i) * 0.31 + 0.12 * mod(n, 2.0));
		vec4 made = ring.z < 0.5 ? boat(s, ring.w, ring.w * 0.23, tone, px)
				: ring.z < 1.5 ? wheel(s, ring.w, 12.0, tone, px) : corner(s, ring.w, tone, px);
		// One is missing from the outer ring.
		color = mix(color, made.rgb, made.a * (i == 6 && n == 5.0 ? 0.0 : 1.0));
	}
	return color;
}

vec3 section(vec2 p, float px) {
	p.y += 26.0 * sin(p.x / 420.0) + 6.0 * sin(p.x / 97.0);
	vec3 pink = vec3(0.86, 0.4, 0.52);
	vec3 teal = vec3(0.35, 0.66, 0.6);
	vec3 color = BRIGHT;
	float y = p.y; // Down the picture from the top of the leaf.
	float top = -165.0;
	float base = 165.0;
	// Vein in the middle, and small ones farther along.
	vec2 v = vec2(mod(p.x + 470.0, 940.0) - 470.0, y - 5.0);
	float size = abs(p.x) < 470.0 ? 1.0 : 0.55;
	float vein = length(v / vec2(1.15, 1.0)) - 96.0 * size;
	if (y > top && y < base) {
		vec3 tissue = BRIGHT * 0.97;
		if (y < top + 34.0 || y > base - 28.0) {
			bool upper = y < 0.0;
			vec2 q = vec2(p.x / (upper ? 44.0 : 36.0), upper ? (y - top) / 34.0 : (y - base) / 28.0);
			vec2 inside = vec2(abs(fract(q.x + 0.06 * sin(q.x * 5.0)) - 0.5), abs(fract(q.y) - 0.5));
			float wall = (0.5 - max(inside.x, inside.y * 0.96)) * 34.0;
			tissue = mix(vec3(0.95, 0.88, 0.9), pink, cover(wall - 2.2, px + 0.5) * 0.85);
			tissue = mix(tissue, pink * 0.65, cover(length((fract(q) - vec2(0.6, 0.62)) * vec2(40.0, 32.0)) - 4.0, px + 0.5) * 0.8);
			float edge = upper ? y - top : base - y;
			tissue = mix(tissue, vec3(0.75, 0.25, 0.4), cover(edge - 4.0, px + 0.6) * 0.8);
			// A mouth in the lower skin.
			float mouth = abs(mod(p.x + 130.0, 260.0) - 130.0);
			if (!upper) {
				tissue = mix(tissue, teal * 0.75, cover(length(vec2(mouth - 10.0, (y - base + 13.0) * 0.8)) - 8.5, px + 0.5));
				tissue = mix(tissue, BRIGHT, cover(mouth - 2.5, px + 0.5));
			}
		} else if (y < top + 142.0) { // Palisade: tall cells shoulder to shoulder.
			float row = floor((y - top - 34.0) / 54.0);
			vec2 q = vec2(p.x / 21.0 + row * 0.5 + 0.13 * sin(p.x / 31.0), (y - top - 34.0) / 54.0);
			vec2 c = floor(q);
			vec2 s = (fract(q) - 0.5) * vec2(21.0, 54.0);
			float d = length(vec2(s.x, max(abs(s.y) - 17.5, 0.0))) - 9.2;
			float beads = grains(s + c * 37.0, 6.4, 2.6, px + 0.4, 0.0) * smoothstep(0.5, -2.0, d);
			vec3 cell = mix(vec3(0.84, 0.93, 0.87), teal * vec3(0.55, 0.8, 0.6), beads);
			tissue = mix(tissue, cell, cover(d, px + 0.5));
			tissue = mix(tissue, teal * 0.6, cover(abs(d) - 0.9, px + 0.5));
		} else { // Spongy cells with air between.
			vec4 cell = cells(p / vec2(38.0, 31.0), 0.95, vec2(38.0, 31.0));
			float air = noise(p / 34.0 + 3.0);
			float wall = cell.x - 1.5 - 9.0 * smoothstep(0.45, 0.8, air);
			float beads = grains(p, 7.2, 2.7, px + 0.4, 0.0) * smoothstep(1.0, 3.5, wall) * smoothstep(13.0, 7.0, wall);
			tissue = mix(tissue, mix(vec3(0.85, 0.93, 0.87), teal * vec3(0.55, 0.8, 0.6), beads), cover(-wall, px + 0.5));
			tissue = mix(tissue, teal * 0.6, cover(abs(wall) - 0.9, px + 0.5));
		}
		if (vein < 0.0) {
			vec4 cell = cells(v / (v.y < 6.0 ? 21.0 : 11.0), 0.7, vec2(v.y < 6.0 ? 21.0 : 11.0));
			float wall = cell.x;
			vec3 wood = mix(vec3(0.97, 0.9, 0.9), vec3(0.78, 0.13, 0.27), cover(wall - 2.8, px + 0.5));
			vec3 bast = mix(vec3(0.8, 0.92, 0.88), teal * 0.55, cover(wall - 1.2, px + 0.4));
			vec3 inside = v.y < 6.0 ? wood : bast;
			vec4 ring = cells(v / 13.0 + 7.0, 0.6, vec2(13.0));
			vec3 sheath = mix(vec3(0.97, 0.9, 0.86), pink * 0.75, cover(ring.x - 1.2, px + 0.4));
			inside = mix(sheath, inside, cover(vein + 15.0, px + 0.5));
			tissue = mix(tissue, inside, cover(vein, px + 0.6));
		}
		color = tissue;
	}
	return color * (0.97 + 0.05 * cloud(p / 90.0));
}

// The one with no label.
vec3 windows(vec2 p, float px) {
	vec2 warp = vec2(cloud(p / 130.0), cloud(p / 130.0 + 31.0)) - 0.5;
	vec2 q = p + warp * 44.0 * smoothstep(0.35, 1.0, px); // Straighter the closer you look.
	vec2 size = vec2(46.0, 34.0);
	vec2 c = floor(q / size);
	vec2 s = fract(q / size); // From the top left of one window.
	vec2 at = (s - 0.5) * size;
	float own = hash(c + 50.0);
	ivec2 n = ivec2(c);
	int code = n.x * n.x * 3 + n.y * 5 + n.x * n.y * 7;
	float on = ((code % 9) + 9) % 9 == 0 ? 0.0 : 1.0;
	for (int i = 0; i < 32; i++) {
		if (abs(dark[i].x - c.x) < 0.5 && abs(dark[i].y - c.y) < 0.5) {
			on *= 1.0 - dark[i].z;
		}
	}
	float near = smoothstep(0.9, 0.22, px);
	// From far away: stained cells in a thin slice.
	vec3 lit_cell = mix(vec3(0.93, 0.76, 0.42), vec3(0.88, 0.66, 0.32), own) * (0.93 + 0.12 * noise(p / 6.0));
	vec3 cell = mix(vec3(0.36, 0.42, 0.48), lit_cell, on);
	vec2 inside = size * 0.5 - abs(at);
	float edge = min(inside.x, inside.y);
	vec2 dot_at = at - (hash2(c + 8.0) - 0.5) * vec2(18.0, 10.0);
	cell = mix(cell, vec3(0.45, 0.25, 0.12), cover(length(dot_at) - 4.6, px + 0.6) * 0.75);
	cell = mix(cell, vec3(0.3, 0.22, 0.16), cover(edge - 2.6, px + 0.7));
	// From close by: rooms, seen through glass across a street.
	vec3 brick = vec3(0.045, 0.05, 0.065) * (0.8 + 0.4 * noise(p / 2.0));
	brick *= 0.85 + 0.15 * step(0.1, fract(p.y / 2.3));
	vec2 r = at / vec2(17.5, 12.0); // The glass runs from -1 to 1.
	float pane = max(abs(r.x), abs(r.y)) - 1.0;
	vec3 lamp = mix(vec3(1.0, 0.8, 0.48), vec3(0.86, 0.95, 0.98), step(0.72, own));
	vec3 inner = lamp * (0.85 - 0.28 * r.y);
	inner *= 1.0 - 0.3 * smoothstep(0.45, 0.4, abs(r.x + 0.1)) * step(r.y, 0.35) * step(-0.8, r.y); // The far wall.
	inner += lamp * 0.6 * smoothstep(0.1, 0.04, abs(r.y + 0.82)) * step(0.25, fract(r.x * 1.5 + own)); // Ceiling lights.
	vec3 shade = vec3(0.1, 0.07, 0.06);
	float things = 0.0;
	float desk = (own - 0.5) * 0.7;
	things = max(things, step(abs(r.x - desk), 0.5) * step(abs(r.y - 0.52), 0.045)); // A desk,
	things = max(things, step(abs(abs(r.x - desk) - 0.45), 0.03) * step(0.5, r.y));
	things = max(things, step(abs(r.x - desk + 0.12), 0.15) * step(abs(r.y - 0.28), 0.14)); // a screen,
	things = max(things, step(abs(r.x - desk + 0.12), 0.02) * step(abs(r.y - 0.45), 0.08));
	float chair = step(abs(r.x - desk - 0.24), 0.11) * step(abs(r.y - 0.42), 0.2); // an empty chair,
	things = max(things, chair * step(0.15, own));
	if (own > 0.42 && own < 0.6) { // a plant in the corner,
		vec2 g = r - vec2(0.78, 0.62);
		things = max(things, step(abs(g.x), 0.09) * step(abs(g.y - 0.22), 0.16));
		things = max(things, step(length(g / vec2(0.17, 0.42)) + 0.35 * sin(atan(g.y, g.x) * 9.0), 1.0));
	}
	if (own > 0.86) { // a coat on its hook.
		vec2 g = r - vec2(-0.72, -0.12);
		things = max(things, step(abs(g.x), 0.07 + 0.08 * smoothstep(-0.3, 0.3, g.y)) * step(abs(g.y), 0.36));
	}
	inner = mix(inner, shade, things * 0.93);
	if (own < 0.24) { // Half-closed blinds.
		float slat = step(0.42, fract(r.y * 6.5));
		inner = mix(inner, lamp * 0.42, slat * step(r.y, own * 5.0 - 0.6));
	}
	vec3 night = mix(vec3(0.05, 0.07, 0.11), vec3(0.09, 0.12, 0.18), 0.5 - 0.5 * r.y) + 0.02 * things;
	vec3 room = mix(night, inner, on);
	room = mix(room, vec3(0.05, 0.05, 0.06), step(abs(r.x), 0.035)); // The bar between panes.
	vec3 near_color = mix(brick, room, cover(pane * 12.0, px + 0.15));
	near_color += lamp * on * 0.16 * exp(-max(pane, 0.0) * 5.0) * step(0.0, pane);
	near_color = mix(near_color, vec3(0.16, 0.17, 0.2), step(abs(r.x), 1.12) * step(abs(r.y - 1.1), 0.07));
	return mix(cell, near_color, near);
}

void fragment() {
	vec2 p = (UV - 0.5) * field + pan;
	float px = field / 1000.0;
	vec3 color = BRIGHT;
	switch (slide) {
		case 0:
			color = onion(p, px);
			break;
		case 1:
			color = stomata(p, px);
			break;
		case 2:
			color = moss(p, px);
			break;
		case 3:
			color = pollen(p, px);
			break;
		case 4:
			color = pond(p, px);
			break;
		case 5:
			color = diatoms(p, px);
			break;
		case 6:
			color = section(p, px);
			break;
		default:
			color = windows(p, px);
			break;
	}
	// The torn edge of the specimen, then a bubble or two under the cover glass.
	float edge = length(p) + 90.0 * cloud(p / 120.0) - 1080.0;
	if (slide < 3 || slide == 7) {
		color = mix(color, BRIGHT, cover(-edge, px + 2.0));
		color = mix(color, color * 0.6, cover(abs(edge) - 3.0, px + 2.0) * 0.5);
	}
	float bubble = length(p - vec2(-930.0, 610.0)) - 120.0;
	if (slide != 5) {
		color = mix(color, BRIGHT * 1.02, cover(bubble + 16.0, px + 1.0) * 0.9);
		color = mix(color, vec3(0.06), cover(abs(bubble + 8.0) - 8.0, px + 4.0));
	}
	COLOR = vec4(color, 1.0);
}
