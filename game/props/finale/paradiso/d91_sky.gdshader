shader_type sky;
#include "res://game/finale/finale_grain.gdshaderinc"
// Garnet dusk as Giovanni di Paolo would have painted it: thin gold circles of stars about the
// place where the beams meet, lapis in the depth, rose at the horizon, and hills far off.

uniform float lit = 0.0; // Rises when the player's light has joined the rest.
const vec3 HEART = vec3(0.0, 0.2107, -0.9776); // The way there from the gate.

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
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

float drift(vec2 p) {
	return cloud(p) * 0.5 + cloud(p * 2.1 + 5.2) * 0.27 + cloud(p * 4.3 + 1.7) * 0.15 + cloud(p * 9.1) * 0.08;
}

float line(float off, float wide) {
	float soft = 0.0011;
	return smoothstep(wide + soft, wide, abs(off));
}

float star(vec2 p, float size, float points) {
	float r = length(p) / size;
	float a = atan(p.y, p.x);
	float shape = mix(0.34, 1.0, pow(abs(cos(a * points * 0.5)), 5.0));
	return smoothstep(shape, shape * 0.72, r);
}

void sky() {
	vec3 w = EYEDIR;
	float up = w.y;
	vec3 wine = vec3(0.05, 0.004, 0.022);
	vec3 garnet = vec3(0.15, 0.008, 0.028);
	vec3 ember = vec3(0.72, 0.085, 0.035);
	vec3 rose = vec3(1.25, 0.5, 0.36);
	vec3 lapis = vec3(0.012, 0.034, 0.17);
	float north = 0.5 - 0.5 * w.z;
	vec2 round_ = w.xz / max(length(w.xz), 0.0001); // The way round, for noise: an angle would leave a seam where it starts again.
	vec3 color = garnet;
	if (up > -0.002) { // Below that the nearest hill hides it.
		vec2 p = w.xz / (abs(up) + 0.35);
		float thick = drift(p * 1.6 + vec2(drift(p * 1.1), 0.0) * 1.4);
		float thin = drift(round_ * 5.0 + vec2(0.0, up * 16.0 + drift(p * 2.0) * 2.0));
		color = mix(garnet, wine, smoothstep(0.12, 0.62, up));
		color = mix(color, lapis, smoothstep(0.28, 0.8, up + (thick - 0.5) * 0.9) * 0.95);
		color = mix(color, lapis * 1.5, smoothstep(0.56, 0.78, thick) * smoothstep(0.1, 0.4, up) * 0.75);
		color = mix(color, garnet * 1.5, smoothstep(0.5, 0.75, 1.0 - thick) * smoothstep(0.7, 0.2, up) * 0.5);
		float glow = exp(-max(up, 0.0) * mix(9.0, 5.6, north));
		color = mix(color, ember, clamp(glow * (0.35 + 0.75 * north) * (0.65 + thin * 0.7), 0.0, 0.95));
		color = mix(color, rose, clamp(exp(-max(up, 0.0) * 17.0) * pow(abs(north), 2.0) * (0.5 + thin * 0.8), 0.0, 0.85));
		// Long bars of cloud lie low, lit from below.
		if (up < 0.3) {
			float bar = smoothstep(0.52, 0.72, drift(round_ * 3.0 + vec2(0.0, up * 42.0)));
			color = mix(color, mix(wine * 1.6, rose, 0.25 + 0.4 * north), bar * smoothstep(0.3, 0.05, up) * smoothstep(0.0, 0.05, up) * 0.55);
		}
	}

	if (up > 0.02) {
		// The circles of the heavens, one inside the other.
		vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), HEART) + vec3(1e-12));
		vec3 over = cross(HEART, across);
		float away = acos(clamp(dot(w, HEART), -1.0, 1.0));
		float turn = atan(dot(w, over), dot(w, across));
		float gold = 0.0;
		float stars = 0.0;
		for (int i = 0; i < 7; i++) {
			float r = 0.6 + float(i) * 0.235 + float(i * i) * 0.008;
			gold += line(away - r, 0.0011) + line(away - r - 0.012, 0.0006) * 0.7;
			if (i % 2 == 0)
				gold += line(away - r + 0.05, 0.0005) * 0.6;
			if (abs(away - r - 0.118) > 0.042) {
				continue; // Its stars are all nearer to it than that.
			}
			float many = floor(26.0 + 13.0 * float(i));
			float k = turn / 6.28318 * many + float(i) * 0.37;
			float own = grain(vec2(floor(k), float(i) + 4.0));
			vec2 at = vec2((fract(k) - 0.5) * 6.28318 / many * sin(away), away - r - 0.118 - (own - 0.5) * 0.05);
			stars += star(at, 0.0085 + 0.007 * own, own > 0.6 ? 8.0 : 6.0) * (0.6 + 0.6 * own);
		}
		// Small stars between them, as many as leaf fell from the brush.
		vec2 grid = vec2(turn * 30.0 * sin(away), away * 34.0);
		vec2 cell = floor(grid);
		float own = grain(cell + 17.0);
		vec2 at = fract(grid) - 0.5 - (vec2(grain(cell + 3.0), grain(cell + 8.0)) - 0.5) * 0.7;
		stars += smoothstep(0.075, 0.03, length(at)) * step(0.62, own) * 0.7;
		float shown = smoothstep(0.12, 0.27, up); // Gone before the farthest hills, or these would cut them off.
		vec3 leaf = vec3(1.0, 0.62, 0.24);
		color += leaf * (gold * 0.55 + stars * 0.95) * shown * (0.75 + 0.5 * lit);
	}

	// Hills behind hills, each redder and paler than the one before it.
	if (up < 0.2 && up > -0.142) { // None is higher, and lower down is only the plain.
		for (int i = up > -0.002 ? 3 : 0; i >= 0; i--) {
			float f = float(i);
			float high = 0.012 + 0.028 * f + (0.035 + 0.018 * f) * (drift(round_ * (2.2 + f * 0.9) + vec2(f * 9.0, f)) - 0.35) + 0.006 * abs(cloud(round_ * 34.0 + vec2(0.0, f)) - 0.5);
			vec3 hill = mix(vec3(0.05, 0.006, 0.025), mix(ember, rose, 0.3) * 0.75, f / 4.2 + 0.05) * (0.45 + 0.65 * north);
			hill = mix(hill, hill + ember * 0.35 * north, smoothstep(high - 0.05, high, up));
			color = mix(color, hill, smoothstep(high, high - 0.0018, up));
		}
	}
	if (up < 0.004) {
		// The plain outside the crater, with old rings in it and mist where it is low.
		vec2 q = w.xz / max(-up, 0.004) * 0.55;
		float far = clamp(-up * 5.0, 0.0, 1.0);
		float bump = drift(q * 0.8) * 0.6 + drift(q * 0.23 + 4.0) * 0.4;
		vec2 cell = floor(q * 0.35);
		vec2 middle = fract(q * 0.35) - 0.5 - (vec2(grain(cell), grain(cell + 9.0)) - 0.5) * 0.4;
		float ring = exp(-pow(abs((length(middle) - 0.12 - 0.14 * grain(cell + 5.0)) * 22.0), 2.0)) * step(0.35, grain(cell + 2.0));
		vec3 land = mix(vec3(0.07, 0.008, 0.045), vec3(0.34, 0.05, 0.05), smoothstep(0.35, 0.65, bump)) + vec3(0.4, 0.09, 0.07) * ring * 0.6;
		land = mix(land, lapis * 1.6, smoothstep(0.55, 0.35, bump) * 0.5);
		color = mix(color, land * 0.75, smoothstep(0.0, 0.7, far));
	}
	color *= mix(1.12, 1.4, lit);
	COLOR = color;
}
