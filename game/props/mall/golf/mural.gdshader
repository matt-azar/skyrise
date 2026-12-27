shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted walls. UV is in meters along the wall and up it. `scene` 0 is
// the surface of the moon, 1 the thing behind hole nine, 2 the Earth coming up.
uniform float power = 1.0;
uniform int scene = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, 1.7)), hash(vec2(floor(i + 1.0 + 0.5), 1.7)), f * f * (3.0 - 2.0 * f));
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float star(vec2 p, float many) {
	vec2 cell = floor(p);
	float pick = hash(cell);
	vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.7 + 0.15;
	float soft = fwidth(p.x) + fwidth(p.y);
	return pick < many ? smoothstep(0.042 + soft, 0.02, length(fract(p) - off)) * (0.25 + 2.2 * pick) : 0.0;
}

// Sharp hills made of straight pieces.
float ridge(float x, float size, float seed) {
	float i = floor(x / size);
	float f = fract(x / size);
	return mix(hash(vec2(i, seed)), hash(vec2(floor(i + 1.0 + 0.5), seed)), f);
}

// A line of paint `wide` meters across, with a soft glow around it.
float paint(float d, float wide) {
	d = abs(d);
	float soft = max(fwidth(d), 0.001);
	return smoothstep(wide + soft, wide - soft * 0.2, d) + 0.22 * exp(-d * 9.0);
}

vec3 planet(vec3 under, vec2 p, vec2 at, float size, vec3 a, vec3 b, float tilt, bool ring) {
	vec2 q = p - at;
	float c = cos(tilt);
	float s = sin(tilt);
	q = vec2(c * q.x + s * q.y, -s * q.x + c * q.y);
	float d = length(q);
	float soft = max(fwidth(d), 0.001);
	float bands = 0.5 + 0.5 * sin(q.y / size * 9.0 + 0.8 * sin(q.x / size * 3.0 + size * 7.0));
	vec3 body = mix(a, b, smoothstep(0.35, 0.65, bands)) * (0.35 + 0.65 * smoothstep(-0.9, 0.7, dot(q, vec2(-0.6, 0.6)) / size));
	under += a * 0.25 * exp(-max(d - size, 0.0) * 5.0 / size) * step(size, d);
	under = mix(under, body, smoothstep(size + soft, size - soft, d));
	if (ring) {
		float e = length(q * vec2(1.0, 4.2)) / size;
		float hoop = smoothstep(1.45, 1.5, e) * smoothstep(2.15, 2.1, e) * (0.55 + 0.45 * step(0.12, abs(e - 1.85)));
		hoop *= 1.0 - step(0.0, q.y) * step(d, size);
		under = mix(under, mix(b, vec3(1.0), 0.35), hoop);
	}
	return under;
}

vec3 moon(vec2 p) {
	vec3 col = mix(vec3(0.16, 0.02, 0.2), vec3(0.008, 0.004, 0.035), smoothstep(0.7, 2.8, p.y));
	col += vec3(0.8, 0.85, 1.0) * (star(p * 3.1, 0.3) + 0.6 * star(p * 7.3 + 5.0, 0.13)) * smoothstep(0.9, 1.6, p.y);
	col = planet(col, p, vec2(-11.6, 2.5), 0.62, vec3(1.0, 0.22, 0.42), vec3(1.0, 0.55, 0.15), 0.35, true);
	col = planet(col, p, vec2(-4.2, 2.75), 0.3, vec3(0.1, 0.75, 0.7), vec3(0.1, 0.3, 0.9), -0.4, false);
	col = planet(col, p, vec2(5.0, 2.35), 0.85, vec3(0.38, 0.14, 0.95), vec3(0.95, 0.2, 0.65), -0.3, true);
	col = planet(col, p, vec2(10.9, 2.9), 0.24, vec3(0.9, 0.75, 0.2), vec3(1.0, 0.4, 0.1), 0.2, false);
	col = planet(col, p, vec2(12.3, 2.3), 0.48, vec3(0.3, 0.9, 0.3), vec3(0.05, 0.5, 0.6), 0.5, false);
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float top = 1.45 - n * 0.42 + (ridge(p.x, 1.5 - n * 0.35, 3.0 + n) - 0.5) * (1.1 - n * 0.3) + (ridge(p.x, 0.31, 9.0 + n) - 0.5) * 0.12;
		vec3 line = i == 0 ? vec3(0.45, 0.12, 1.0) : (i == 1 ? vec3(1.0, 0.15, 0.6) : vec3(0.05, 0.9, 0.85));
		float d = top - p.y;
		float soft = max(fwidth(p.y), 0.002);
		vec3 rock = line * (0.035 + 0.10 * smoothstep(0.9, 0.0, d) * (0.4 + 0.6 * noise2(p * vec2(9.0, 26.0) + n * 7.0)));
		// Craters on the nearest hill.
		if (i == 2) {
			vec2 cell = vec2(floor(p.x / 1.7), 0.0);
			vec2 at = vec2((cell.x + 0.3 + 0.4 * hash(cell)) * 1.7, 0.22 + 0.16 * hash(cell + 5.0));
			float e = length((p - at) * vec2(1.0, 2.7)) - (0.2 + 0.25 * hash(cell + 2.0));
			rock += line * paint(e, 0.012) * 0.6;
		}
		col = mix(col, rock, smoothstep(-soft, soft, d));
		col += line * paint(d, 0.014) * 0.85;
	}
	return col;
}

vec3 hole(vec2 p) {
	vec2 q = p - vec2(-15.9, 1.95);
	float d = length(q);
	vec3 col = vec3(0.012, 0.004, 0.04) + vec3(0.12, 0.02, 0.2) * noise2(p * 0.8) * exp(-d * 0.35);
	// Starlight bends around it.
	vec2 bent = q * (1.0 - 0.75 / max(d * d, 0.2));
	col += vec3(0.8, 0.88, 1.0) * star(bent * 3.2 + 40.0, 0.28) * smoothstep(0.95, 1.6, d);
	float turn = atan(q.y, q.x);
	float streak = 0.55 + 0.45 * noise2(vec2(d * 26.0, turn * 2.0 + 40.0 / max(d, 0.3) + TIME * 0.12));
	vec3 hot = mix(vec3(1.0, 0.72, 0.35), vec3(1.0, 0.16, 0.25), smoothstep(0.85, 1.5, d));
	hot = mix(hot, vec3(0.4, 0.08, 0.95), smoothstep(1.3, 2.3, d));
	col += hot * streak * exp(-abs(d - 1.0) * 4.5) * step(0.8, d) * 1.1;
	col *= smoothstep(0.78, 0.84, d);
	col += vec3(1.0, 0.8, 0.5) * paint(d - 0.84, 0.012) * 0.9;
	float away = length(q * vec2(1.0, 7.5));
	vec3 flat_hot = mix(vec3(1.0, 0.8, 0.45), vec3(1.0, 0.13, 0.35), smoothstep(0.9, 2.0, away));
	flat_hot = mix(flat_hot, vec3(0.35, 0.06, 0.95), smoothstep(1.8, 3.4, away));
	float disc = smoothstep(0.86, 1.0, away) * smoothstep(3.6, 1.4, away);
	disc *= 0.45 + 0.55 * noise2(vec2(away * 14.0, q.x * 1.5 + TIME * 0.2));
	return mix(col, flat_hot, disc * (q.y < 0.05 ? 1.0 : 0.6 * step(0.84, d)));
}

vec3 earth(vec2 p) {
	vec3 col = vec3(0.006, 0.006, 0.03) + vec3(0.8, 0.88, 1.0) * (star(p * 3.1, 0.3) + 0.6 * star(p * 7.3 + 5.0, 0.13));
	vec2 q = p - vec2(-15.3, 1.1);
	float d = length(q) - 1.75;
	float land = noise2(q * 1.5 + 3.0) * 0.6 + noise2(q * 4.0) * 0.3 + noise2(q * 9.0) * 0.1;
	vec3 body = mix(vec3(0.01, 0.12, 0.6), vec3(0.08, 0.75, 0.3), smoothstep(0.5, 0.54, land));
	body = mix(body, vec3(0.75, 0.95, 1.0), 0.7 * smoothstep(0.55, 0.8, noise2(q * vec2(2.0, 5.0) + 11.0)));
	body *= 0.12 + 0.88 * smoothstep(-0.9, 1.2, dot(q, vec2(0.5, 0.75)));
	col += vec3(0.1, 0.45, 1.0) * 0.7 * exp(-max(d, 0.0) * 5.0);
	col = mix(col, body, smoothstep(0.006, -0.006, d));
	float top = 0.75 + (ridge(p.x, 1.1, 4.0) - 0.5) * 0.35 + (ridge(p.x, 0.27, 8.0) - 0.5) * 0.08;
	float under = top - p.y;
	vec3 line = vec3(1.0, 0.62, 0.1);
	col = mix(col, line * 0.06 * (0.4 + noise2(p * vec2(9.0, 26.0))), smoothstep(-0.003, 0.003, under));
	return col + line * paint(under, 0.014) * 0.85;
}

void fragment() {
	vec3 col = scene == 0 ? moon(UV) : (scene == 1 ? hole(UV) : earth(UV));
	ALBEDO = col * (0.015 + 0.985 * power);
}
