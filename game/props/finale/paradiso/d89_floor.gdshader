shader_type spatial;
// The floor of 89: blush alabaster, with circles of copper let into it. Copper has gone green
// in places. The shadow of the earth lies over it as a long blue point that ends at the dais.
render_mode ambient_light_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/props/finale/paradiso/d89_air.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.88, 0.74, 0.66);
uniform vec3 stone_two : source_color = vec3(0.72, 0.47, 0.46);
uniform vec3 porphyry : source_color = vec3(0.42, 0.05, 0.12);
uniform vec3 lapis : source_color = vec3(0.045, 0.10, 0.42);
uniform vec3 malachite : source_color = vec3(0.09, 0.36, 0.33);
uniform vec3 copper : source_color = vec3(0.80, 0.33, 0.17);
uniform vec3 leaf : source_color = vec3(1.0, 0.72, 0.34);
uniform vec3 patina : source_color = vec3(0.26, 0.60, 0.53);
uniform vec4 glass[12]; // The figure in the air: each petal's color, and how much of it is there.
uniform vec3 glass_at = vec3(0.0, 17.5, -19.0);

varying vec3 at;
varying vec3 facing;

const float TURN = 6.2831853;

float soft_of(float x) { return max(fwidth(x), 0.0008); }

float inside(float x) { // 1 where x is below 0.
	float s = soft_of(x);
	return smoothstep(s, -s, x);
}

float line(float x, float half_wide) {
	float s = soft_of(x) * 0.75;
	return smoothstep(half_wide + s, half_wide - s, abs(x)) * clamp(half_wide * 2.8 / s, 0.0, 1.0);
}

// The nearest of `count` places on a circle of radius `out`: where the point is, seen from it. +y is outward.
vec2 around(float r, float a, float count, float out_, float shift, out float which) {
	float step_ = TURN / count;
	which = floor(a / step_ + shift + 0.5);
	float b = a - (which - shift) * step_;
	return vec2(sin(b) * r, cos(b) * r - out_);
}

float star(vec2 p, float size, float points) {
	float a = atan(p.x, p.y);
	float r = length(p) / size;
	float arm = mix(0.30, 1.0, pow(abs(cos(a * points * 0.5)), 5.0));
	return smoothstep(arm, arm - 0.25 - fwidth(r), r);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	float r = length(at.xz);
	float a = atan(at.x, -at.z);
	vec3 wide = texture(stone_grain, at.xz / 5.0).rgb;
	vec3 fine = texture(stone_grain, at.zx / 1.4 + 0.3).rgb;
	float cloud = dot(wide, vec3(0.333));
	float close = dot(fine, vec3(0.333));
	vec3 color = mix(stone_two, stone, smoothstep(0.2, 0.75, cloud)) * mix(0.82, 1.12, close);
	float inlay = 0.0; // Copper and gold.
	float golden = 0.0;
	float dark = 0.0; // Polished dark stones mirror more.
	float which;
	vec2 p;

	// On the dais: a rose of five petals within rings, under the player.
	float top = step(r, 3.46);
	float low = step(3.46, r) * step(r, 4.36);
	if (r < 4.4) {
		color = mix(color, porphyry * mix(0.8, 1.2, close), low);
		float five = abs(cos(a * 2.5));
		float curve_ = 0.45 + 0.62 * pow(abs(five), 0.8);
		float field = inside(r - 1.32);
		color = mix(color, lapis * mix(0.7, 1.25, cloud), field * top);
		dark = max(dark, field * top);
		color = mix(color, stone * 1.05, inside(r - curve_) * top);
		inlay = max(inlay, top * max(line(r - curve_, 0.012), max(line(r - 1.32, 0.02), max(line(r - 1.40, 0.007), line(r - 3.30, 0.02)))));
		inlay = max(inlay, top * line(r - 0.20, 0.012));
		golden = max(golden, top * max(inside(r - 0.10), star(vec2(sin(a) * r, cos(a) * r), 0.2, 5.0)));
		inlay = max(inlay, top * line((fract(a / TURN * 48.0) - 0.5) / 48.0 * TURN * r, 0.006) * step(1.40, r) * step(r, 1.55));
	} else {
		// Rings of copper, wide and thin beside each other.
		float ring = 0.0;
		const float WIDE[6] = float[](5.1, 8.75, 12.7, 17.4, 22.6, 24.9);
		for (int i = 0; i < 6; i++) {
			ring = max(ring, max(line(r - WIDE[i], 0.06), line(r - WIDE[i] - 0.15, 0.014)));
			color = mix(color, porphyry * 0.8, line(r - WIDE[i] - 0.105, 0.03));
		}
		inlay = max(inlay, ring);
		if (r > 5.24 && r < 8.7) { // Circles that reach into one another.
			float far_a = 1e3;
			float far_b = 1e3;
			for (int k = -1; k <= 1; k++) {
				float step_ = TURN / 18.0;
				float b = a - (floor(a / step_ + 0.5) + float(k)) * step_;
				float q = length(vec2(sin(b) * r, cos(b) * r - 6.97));
				if (q < far_a) { far_b = far_a; far_a = q; } else if (q < far_b) far_b = q;
				inlay = max(inlay, max(line(q - 1.62, 0.018), line(q - 0.42, 0.010)));
				golden = max(golden, star(vec2(sin(b) * r, cos(b) * r - 6.97), 0.34, 8.0));
			}
			float both = inside(far_b - 1.60); // Where two of them meet.
			color = mix(color, porphyry * mix(0.75, 1.3, close), both * (1.0 - inside(far_a - 0.40)));
			color = mix(color, lapis * mix(0.8, 1.3, cloud), inside(far_a - 0.40));
			dark = max(dark, max(both, inside(far_a - 0.40)));
		} else if (r > 8.89 && r < 12.66) { // The calm blue ring, with painted stars.
			color = lapis * mix(0.62, 1.45, cloud) * mix(0.85, 1.15, close);
			dark = 1.0;
			float row = floor((r - 8.89) / 0.62);
			float count = floor((8.89 + row * 0.62) * 7.0);
			p = around(r, a, count, 9.2 + row * 0.62, fract(row * 0.5), which);
			float chance = luck(vec2(which, row * 7.0 + 3.0));
			p += (vec2(luck(vec2(which, row)), luck(vec2(row, which + 5.0))) - 0.5) * 0.4;
			golden = max(golden, star(p, mix(0.035, 0.13, chance * chance), chance > 0.6 ? 8.0 : 6.0) * step(0.2, chance));
		} else if (r > 12.85 && r < 17.36) { // Roundels of precious stone, each with a rose of five petals.
			p = around(r, a, 20.0, 15.12, 0.0, which);
			float q = length(p);
			float turn = atan(p.x, p.y);
			float kind = mod(which + 100.0, 3.0);
			vec3 gem = kind < 0.5 ? lapis * 1.1 : kind < 1.5 ? porphyry : malachite;
			float petals = 0.30 + 0.95 * pow(abs(cos(turn * 2.5)), 0.65);
			float within = inside(q - 1.72);
			color = mix(color, gem * mix(0.65, 1.35, close), within);
			dark = max(dark, within);
			float bed = inside(q - petals);
			color = mix(color, mix(stone, stone_two, q / 1.3) * mix(0.85, 1.1, close), bed);
			dark *= 1.0 - bed;
			inlay = max(inlay, max(line(q - 1.72, 0.035), max(line(q - 1.50, 0.009), line(q - petals, 0.016))));
			inlay = max(inlay, line(fract(turn / TURN * 5.0 + 0.5) - 0.5, 0.012) * bed * step(0.3, q) * step(q, 0.95));
			golden = max(golden, max(inside(q - 0.16), line(q - 0.26, 0.012)));
			for (int s = -1; s <= 1; s += 2) { // Small ones in the corners between.
				vec2 c = around(r, a, 20.0, 15.12 + float(s) * 1.62, 0.5, which);
				float z = length(c);
				color = mix(color, (s > 0 ? porphyry : lapis) * mix(0.7, 1.3, close), inside(z - 0.44));
				inlay = max(inlay, line(z - 0.44, 0.022));
				golden = max(golden, star(c, 0.24, 8.0));
				dark = max(dark, inside(z - 0.44));
			}
		} else if (r > 17.6 && r < 22.56) { // Rays, straight and waving by turns, over open stone.
			float k = (r - 17.6) / 4.96;
			p = around(r, a, 72.0, 0.0, 0.0, which);
			float odd = mod(which + 144.0, 2.0);
			float x = p.x + odd * 0.09 * sin(k * 19.0) * (1.0 - k);
			float half_wide = mix(0.085, 0.004, k) * mix(1.0, 0.75, odd);
			inlay = max(inlay, line(x, half_wide) * step(0.02, k));
			p = around(r, a, 72.0, 21.9, 0.5, which);
			golden = max(golden, star(p, 0.13, 8.0));
		} else if (r > 22.76 && r < 24.86) { // Scallops.
			p = around(r, a, 64.0, 22.80, 0.0, which);
			vec2 next = around(r, a, 64.0, 23.85, 0.5, which);
			float q = length(p);
			float z = length(next);
			inlay = max(inlay, max(line(q - 1.16, 0.016) , line(z - 1.16, 0.016) * step(1.16, q)));
			float fanned = line((fract(atan(p.x, p.y) * 4.0) - 0.5) / 4.0 * q, 0.008) * step(q, 1.0) + line((fract(atan(next.x, next.y) * 4.0) - 0.5) / 4.0 * z, 0.008) * step(z, 1.0) * step(1.16, q);
			inlay = max(inlay, fanned);
			color = mix(color, color * vec3(0.86, 0.62, 0.62), step(q, 1.16) * smoothstep(1.16, 0.2, q));
		}
	}

	// The faces of the steps are gilded, with leaves.
	float riser = step(r, 4.4) * smoothstep(0.7, 0.4, n.y);
	golden = mix(golden, 1.0, riser);
	float leafy = abs(fract(a / TURN * 120.0) - 0.5) * 2.0;
	float worn = smoothstep(0.46, 0.62, soft_noise(at.xz * 1.3) * 0.65 + close * 0.45);
	vec3 metal = mix(copper, leaf, golden) * mix(0.8, 1.15, close);
	float laid = max(inlay, golden);
	float green = inlay * (1.0 - golden) * worn;

	// The earth's shadow comes from the south and ends in a point at the dais.
	float half_wide = (r - 4.3) * 0.17;
	float off = abs(at.x) - half_wide;
	float shade = (1.0 - smoothstep(-0.10 - r * 0.012, 0.05 + r * 0.012, off)) * step(0.0, at.z) * step(4.3, r);
	float bound = line(off - 0.10, 0.012) * step(0.0, at.z) * step(4.37, r) * step(r, 24.8);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 bent = normalize(n + vec3(fine.r - 0.5, 0.0, wide.g - 0.5) * 0.035);
	vec3 light = finale_light(at, bent, COLOR.r, vec2(COLOR.r), 0.3);
	light *= mix(vec3(0.42, 0.26, 0.72), vec3(1.0), smoothstep(0.2, 0.9, COLOR.r));
	light *= mix(1.12, 0.72, smoothstep(8.0, 25.0, r)); // It is brightest under the turning lights.
	light *= mix(vec3(1.0), vec3(0.16, 0.24, 0.80), shade);

	vec3 back = reflect(-view, bent);
	float edge = 0.05 + 0.75 * pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0);
	vec3 mirrored = surroundings(back) * mix(vec3(1.0), vec3(0.4, 0.5, 1.0), shade);
	// The figure in the air is seen in the floor.
	if (back.z < -0.02) {
		vec2 q = (at + back * ((glass_at.z - at.z) / back.z)).xy - glass_at.xy;
		q /= 1.12;
		float far = length(q);
		float slot = mod(atan(q.x, q.y) / TURN * 12.0 + 0.5, 12.0);
		vec4 pane = glass[int(slot)];
		mirrored += pane.rgb * pane.a * 2.6 * smoothstep(9.6, 6.5, far) * smoothstep(0.6, 2.4, far) * smoothstep(0.5, 0.3, abs(fract(slot) - 0.5));
	}
	vec3 note = waves_at(r);
	vec3 body = color * light + mirrored * edge * mix(0.30, 0.55, dark);
	vec3 shining = metal * (light * 0.55 + mirrored * 0.5);
	shining *= mix(1.0, 0.35 + 0.65 * smoothstep(0.15, 0.5, leafy), riser);
	shining = mix(shining, patina * light * 0.9, green * 0.8);
	vec3 sum = mix(body, shining, laid);
	sum += bound * leaf * 0.8;
	sum += note * (color * 0.55 + laid * 1.1);
	ALBEDO = mix(color * 0.5, metal * 0.3, laid);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.28, 0.36, laid) + green * 0.4;
	METALLIC = laid * 0.6 * (1.0 - green);
	SPECULAR = 0.4;
	EMISSION = sum;
}
