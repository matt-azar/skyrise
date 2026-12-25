shader_type spatial;
// The great pearl from within. Below it turns to lapis with gold stars between gold rings,
// and above it closes in flutes with a gold edge on each.
render_mode unshaded;
#include "d87_pearl.gdshaderinc"

varying vec3 p;
varying vec3 at;
varying vec3 wall;

void vertex() {
	p = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wall = NORMAL;
}

void fragment() {
	vec3 n = normalize(wall);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 out_ = p.xz - vec2(0.0, pearl_axis(p.y));
	float a = pearl_angle(p);
	float r = length(out_);
	float s = pearl_growth(a, p.y);
	float f = fract(s);
	float calm = smoothstep(27.0, 24.0, p.y);
	vec3 lines = pearl_lines(p, p.y > 26.0 ? p.y / 5.2 : s);
	float reach = pearl_reach(p);
	// Under each lip lies a shadow, and its own edge is thin and bright.
	float under = smoothstep(0.0, 0.16, f) * 0.55 + 0.45;
	float rim = smoothstep(0.8, 0.915, f) * smoothstep(0.955, 0.92, f);
	float open = mix(1.0, under, calm);
	float fold = pow(abs(1.0 - abs(sin(12.0 * a))), 2.0) * smoothstep(29.5, 36.0, p.y);
	open *= mix(1.0, 0.72 + 0.28 * fold, smoothstep(30.0, 36.0, p.y));
	open *= 1.0 - 0.5 * smoothstep(17.0, 23.0, p.y) * calm; // Below the gallery.
	float bump = pearl_cloud(p * 0.8) - 0.5;
	vec3 bent = normalize(n + vec3(bump, lines.x * 0.4 - lines.y * 0.3, -bump) * 0.12);

	// Down where the lapis begins, its edge follows the lines of growth.
	float deep = smoothstep(-15.5, -20.5, p.y + (pearl_cloud(p * 0.3) - 0.5) * 6.0 + lines.z * 1.2);
	vec3 color = vec3(0.0);
	if (deep < 0.999) {
		color = pearl(p, at, bent, n, view, open, reach * mix(1.0, under, calm), lines, p.y > 26.0 ? 0.55 : 0.46);
		color *= 1.0 + rim * 0.2 * calm;
	}
	if (deep > 0.001) {
		float grain = pearl_cloud(p * 1.1) * 0.6 + pearl_cloud(p * 5.0) * 0.4;
		float ring_ = r / 2.45;
		float which = floor(ring_);
		float inside = fract(ring_);
		vec3 blue = PEARL_LAPIS * mix(0.65, 1.7, grain) * (mod(which, 2.0) < 1.0 ? 1.0 : 1.35);
		float gold = pearl_line(r, 2.45, 0.055) + pearl_line(r + 0.17, 2.45, 0.016);
		float count = max(floor(6.2832 * (which + 0.5) * 2.45 / 2.0), 5.0);
		float turn = (a / 6.2832 + 0.5) * count + which * 0.37;
		vec3 dice = vec3(pearl_chance(vec3(floor(turn), which, 2.0)), pearl_chance(vec3(floor(turn), which, 6.0)), pearl_chance(vec3(floor(turn), which, 11.0)));
		vec2 q = vec2((fract(turn) - 0.5) * 6.2832 * r / count, (inside - 0.5) * 2.45) - (dice.xy - 0.5) * vec2(0.7, 0.8);
		float size = mix(0.2, 0.46, dice.z * dice.z);
		gold += pearl_star(q / size, 8.0) * step(1.0, which);
		vec2 speck = fract(vec2(turn * 2.0, inside * 3.0)) - 0.5;
		gold += smoothstep(0.1, 0.05, length(speck + (dice.yz - 0.5) * 0.5)) * 0.7 * step(1.0, which);
		// A sun in the very middle.
		float rays = pow(abs(cos(a * 12.0)), 4.0);
		gold += step(which, 0.5) * smoothstep(0.02, -0.02, r - 0.75 - rays * 1.2 * step(0.85, r));
		gold = clamp(gold, 0.0, 1.0);
		vec3 painted = blue * (finale_light(at, n, 1.0, vec2(reach, 0.0), 0.6) * 1.3 + 0.12);
		painted = mix(painted, pearl_gilt(p, at, n, view, max(reach, 0.5), 0.12) + PEARL_GOLD * 0.05, gold);
		color = mix(color, painted, deep);
	}

	// Round the gallery's wall: a skirting, and a frieze with the moon's phases and stars.
	if (p.y > 25.9 && p.y < 31.0) {
		float up = p.y - 30.1;
		float band = smoothstep(0.42, 0.41, abs(up)) + smoothstep(26.34, 26.33, p.y);
		float gold = pearl_line(abs(up) - 0.47, 40.0, 0.022) + pearl_line(abs(up) - 0.37, 40.0, 0.006) + pearl_line(p.y - 26.37, 40.0, 0.022);
		float turn = (a / 6.2832 + 0.5) * 80.0;
		vec2 q = vec2((fract(turn) - 0.5) * 6.2832 * r / 80.0, up);
		float cell = floor(turn);
		float far = length(q);
		float soft = fwidth(far) + 0.002;
		float moon = 0.0;
		if (mod(cell, 2.0) < 1.0) {
			float share = (cell + 0.5) / 80.0;
			float half_ = sqrt(max(0.0484 - q.y * q.y, 0.0));
			moon = smoothstep(0.22 + soft, 0.22, far) * smoothstep(-soft, soft, q.x * (share < 0.5 ? 1.0 : -1.0) - cos(share * 6.2832) * half_);
			gold += smoothstep(0.008 + soft, 0.006, abs(far - 0.25));
		} else {
			gold += pearl_star(q / 0.24, 8.0) * step(abs(up), 0.4);
		}
		vec3 blue = PEARL_LAPIS * mix(0.6, 1.7, pearl_cloud(p * 2.2)) * (finale_light(at, n, 1.0, vec2(1.0, 0.0), 0.5) * 1.2 + 0.12);
		color = mix(color, blue, clamp(band, 0.0, 1.0));
		color = mix(color, vec3(0.85, 0.87, 0.92) * (finale_light(at, n, 1.0, vec2(1.0, 0.0), 0.4) + 0.1), moon);
		color = mix(color, pearl_gilt(p, at, bent, view, 1.0, 0.09), clamp(gold, 0.0, 1.0));
	}
	// Between them an arcade is inlaid in the shell: round arches that cross, lapis with stars over them, and a wheel in every bay.
	if (p.y > 26.38 && p.y < 29.64) {
		float bays = 40.0;
		float wide = 6.2832 * r / bays;
		float turn = (a / 6.2832 + 0.5) * bays;
		vec2 q = vec2((fract(turn) - 0.5) * wide, p.y - 27.92);
		vec2 half_ = vec2((fract(turn + 0.5) - 0.5) * wide, q.y);
		float soft = fwidth(p.y) + fwidth(q.y) + 0.001;
		float arch = q.y > 0.0 ? length(q) : abs(q.x);
		float other = half_.y > 0.0 ? length(half_) : abs(half_.x);
		float radius_ = wide * 0.5 - 0.05;
		float gold = 0.0;
		float silver = 0.0;
		gold += pearl_line(arch - radius_, 40.0, 0.026) + pearl_line(arch - radius_ + 0.10, 40.0, 0.008);
		// The arches between them pass behind these, and end at the wheels.
		vec2 m = q - vec2(0.0, -0.18);
		float far = length(m);
		silver += (pearl_line(other - radius_, 40.0, 0.024) + pearl_line(other - radius_ + 0.09, 40.0, 0.006)) * step(0.0, q.y) * smoothstep(0.61, 0.61 + soft, far);
		float outside = smoothstep(-soft, soft, arch - radius_) * smoothstep(-soft, soft, other - radius_) * step(0.0, q.y);
		vec2 g = vec2(turn * 13.0, p.y / 0.262);
		g.x += floor(g.y) * 0.5;
		// Only whole stars: the middle of each is clear of the arches and the frieze.
		vec2 star_at = vec2(((floor(g.x) + 0.5 - floor(g.y) * 0.5) / 13.0 - floor(turn) - 0.5) * wide, (floor(g.y) + 0.5) * 0.262 - 27.92);
		vec2 star_half = vec2((0.5 - abs(star_at.x) / wide) * wide, star_at.y);
		float clear_ = step(radius_ + 0.10, length(star_at)) * step(radius_ + 0.10, length(star_half)) * step(star_at.y, 1.63);
		gold += pearl_star((fract(g) - 0.5) / 0.34, 6.0) * clear_;
		// Capitals and feet.
		float foot = abs(abs(q.x) - wide * 0.5);
		gold += smoothstep(0.17, 0.17 - soft, foot) * (pearl_line(q.y, 40.0, 0.03) + pearl_line(q.y + 0.12, 40.0, 0.012));
		gold += smoothstep(0.15, 0.15 - soft, foot) * pearl_line(p.y - 26.52, 40.0, 0.035);
		// The wheel: circles inside circles, with rays between them.
		float cell = floor(turn);
		float disk = smoothstep(0.47 + soft, 0.47, far);
		float heart = smoothstep(0.17 + soft, 0.17, far);
		gold += pearl_line(far - 0.50, 40.0, 0.018) + pearl_line(far - 0.60, 40.0, 0.006) + pearl_line(far - 0.18, 40.0, 0.010);
		gold += pearl_star(m / (0.36 + 0.09 * mod(cell, 2.0)), mod(cell, 2.0) < 1.0 ? 12.0 : 8.0) * (1.0 - heart);
		silver += heart;
		float ray = abs(fract(atan(m.x, m.y) / 6.2832 * 24.0) - 0.5) / 24.0 * 6.2832 * far;
		gold += smoothstep(0.012 + soft, 0.012, ray) * smoothstep(0.60, 0.64, far) * smoothstep(0.92 - 0.12 * mod(floor(atan(m.x, m.y) / 6.2832 * 24.0), 2.0), 0.70, far) * 0.9;
		// A stem with leaves climbs up to it.
		float stem = abs(q.x + 0.05 * sin(p.y * 9.0));
		float below = step(p.y, 27.14) * step(26.55, p.y);
		gold += smoothstep(0.012 + soft, 0.010, stem) * below;
		vec2 leaf_at = vec2(abs(q.x) - 0.12, fract(p.y / 0.2) * 0.2 - 0.09);
		silver += smoothstep(1.0 + soft * 14.0, 1.0, length(vec2(leaf_at.x + leaf_at.y * 0.4, leaf_at.y - leaf_at.x * 0.7) / vec2(0.09, 0.035))) * below;
		vec3 blue = PEARL_LAPIS * mix(0.6, 1.8, pearl_cloud(p * 2.2)) * (finale_light(at, n, 1.0, vec2(1.0, 0.0), 0.5) * 1.2 + 0.12);
		color = mix(color, blue, clamp(outside + disk, 0.0, 1.0));
		color = mix(color, vec3(0.62, 0.68, 0.80) * (finale_light(at, n, 1.0, vec2(1.0, 0.0), 0.4) + 0.15), clamp(silver, 0.0, 1.0));
		color = mix(color, pearl_gilt(p, at, bent, view, 1.0, 0.09), clamp(gold, 0.0, 1.0));
	}
	// Stars in the flutes, fewer and smaller as they rise.
	if (p.y > 31.2 && p.y < 38.3) {
		float rise = (p.y - 31.2) / 7.1;
		float turn = (a / 6.2832 + 0.5) * 144.0;
		float row = p.y / 0.78;
		vec2 cell = vec2(floor(turn + floor(row) * 0.5), floor(row));
		vec2 q = vec2((fract(turn + cell.y * 0.5) - 0.5) * 6.2832 * r / 144.0, (fract(row) - 0.5) * 0.78);
		float chance = pearl_chance(vec3(cell, 8.0));
		float size = mix(0.10, 0.27, chance * chance) * (1.0 - 0.55 * rise);
		float gold = pearl_star(q / size, 8.0) * step(rise * 0.75, pearl_chance(vec3(cell, 3.0)));
		color = mix(color, pearl_gilt(p, at, bent, view, 1.0, 0.09), gold * smoothstep(0.5, 0.2, fwidth(row)));
	}
	// A gold edge on every flute, and the ring round the opening.
	if (p.y > 28.0) {
		float ridge = abs(sin(12.0 * a)) * r / 12.0;
		float gold = smoothstep(0.06 + fwidth(ridge), 0.06, ridge) * smoothstep(31.0, 32.0, p.y);
		gold = max(gold, smoothstep(38.7, 38.75, p.y));
		gold = max(gold, pearl_line(p.y - 38.45, 40.0, 0.035));
		color = mix(color, pearl_gilt(p, at, bent, view, 1.0, 0.16) * 1.1, clamp(gold, 0.0, 1.0));
	}
	ALBEDO = color;
}
