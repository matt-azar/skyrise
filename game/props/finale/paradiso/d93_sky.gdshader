shader_type sky;
// The air of Saturn, as Giovanni di Paolo drew heaven: circles in circles of thinner and thinner
// gold, with rays from the middle, where the ladder goes. Below is lapis. High up the middle opens,
// and there the stars are.
render_mode use_debanding;

uniform float opened : hint_range(0.0, 1.0) = 0.0; // How far the player has come up.
uniform float risen : hint_range(0.0, 1.0) = 0.0; // Brighter as they climb.

float chance(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float line(float x, float at, float half_) {
	float soft = max(fwidth(x), 0.0004);
	return 1.0 - smoothstep(half_, half_ + soft * 1.5, abs(x - at));
}

float stars(vec3 way, float many, float often) {
	vec3 p = way * many;
	vec3 cell = floor(p);
	vec3 off = fract(p) - 0.5;
	float have = step(1.0 - often, chance(cell));
	float far = length(off - (vec3(chance(cell + 3.0), chance(cell + 5.0), chance(cell + 9.0)) - 0.5) * 0.5);
	return have * smoothstep(0.16, 0.02, far) * (0.3 + 0.7 * chance(floor(cell + 1.0 + 0.5)));
}

// The Twins, Dante's own stars, where he comes to next.
const vec2 TWINS[14] = vec2[](vec2(-0.05, 0.30), vec2(-0.18, 0.26), vec2(-0.09, 0.16), vec2(-0.20, 0.13), vec2(-0.03, 0.10), vec2(-0.12, -0.06), vec2(-0.24, -0.05), vec2(0.01, 0.13), vec2(0.15, 0.12), vec2(-0.02, -0.18), vec2(-0.15, -0.21), vec2(-0.26, -0.18), vec2(0.03, -0.27), vec2(0.11, 0.01));
const ivec2 JOINED[13] = ivec2[](ivec2(0, 2), ivec2(1, 3), ivec2(2, 4), ivec2(3, 2), ivec2(4, 7), ivec2(7, 8), ivec2(2, 5), ivec2(3, 6), ivec2(5, 9), ivec2(5, 10), ivec2(6, 11), ivec2(9, 12), ivec2(7, 13));

float twins(vec2 p) {
	float lit = 0.0;
	for (int i = 0; i < 14; i++) {
		vec2 off = p - TWINS[i];
		float size = i < 2 ? 0.024 : 0.014;
		float far = length(off) / size * (1.0 - 0.42 * cos(atan(off.y, off.x) * 8.0));
		lit = max(lit, smoothstep(1.0, 0.55, far));
	}
	for (int i = 0; i < 13; i++) {
		vec2 a = TWINS[JOINED[i].x];
		vec2 b = TWINS[JOINED[i].y] - a;
		float t = clamp(dot(p - a, b) / dot(b, b), 0.0, 1.0);
		lit = max(lit, smoothstep(0.0028, 0.0012, length(p - a - b * t)) * 0.45 * step(0.08, t) * step(t, 0.92));
	}
	return lit;
}

void sky() {
	vec3 way = EYEDIR;
	float down = acos(clamp(way.y, -1.0, 1.0)); // From straight up, in radians.
	float turn = atan(way.x, way.z);
	vec3 lapis = vec3(0.011, 0.024, 0.125);
	vec3 low = vec3(1.25, 0.86, 0.42);
	vec3 middle = vec3(1.42, 1.02, 0.50);
	vec3 high = vec3(1.75, 1.40, 0.84);
	vec3 color = mix(low, middle, smoothstep(1.57, 1.05, down));
	color = mix(color, high, smoothstep(1.10, 0.35, down));
	// Each sphere is a little paler than the one outside it, and has an engraved edge.
	float step_ = 0.132;
	float k = down / step_;
	float inside = fract(k);
	float in_sky = smoothstep(1.50, 1.30, down) * smoothstep(0.10, 0.30, down);
	color *= 1.0 + (inside - 0.5) * 0.34 * in_sky;
	float edge = line(inside, 0.03, 0.012) + line(inside, 0.10, 0.004) * 0.6 + line(inside, 0.955, 0.004) * 0.6;
	// And a thin band of lapis, paler and paler toward the middle.
	float blue = smoothstep(0.875, 0.88, inside) * smoothstep(0.965, 0.96, inside);
	color = mix(color, mix(vec3(0.06, 0.13, 0.55), vec3(0.45, 0.55, 1.1), smoothstep(1.3, 0.25, down)), blue * mix(0.9, 0.6, smoothstep(1.3, 0.3, down)) * in_sky);
	color = mix(color, vec3(0.74, 0.43, 0.13), clamp(edge, 0.0, 1.0) * 0.8 * in_sky);
	// Rays, long and wavy by turns, from sphere to sphere.
	float many = 72.0;
	float one = turn / 6.2831853 * many;
	float wave = sin(k * 6.2831853) * 0.10 * mod(floor(one), 2.0);
	float ray = abs(fract(one + wave) - 0.5);
	float reach = smoothstep(1.30, 0.2, down);
	float thin = smoothstep(0.09 * (1.0 - inside) + 0.012, 0.0, ray) * smoothstep(0.12, 0.2, inside);
	color = mix(color, color * vec3(1.40, 1.32, 1.15) + 0.05, thin * 1.0 * reach * in_sky);
	// Gold stars along each sphere.
	float seat = turn / 6.2831853 * floor(20.0 + floor(k) * 9.0);
	vec2 star = vec2((fract(seat) - 0.5) / floor(20.0 + floor(k) * 9.0) * 6.2831853 * sin(max(down, 0.01)), (inside - 0.55) * step_);
	float size = 0.0085;
	float points = 0.62 + 0.38 * cos(atan(star.x, star.y) * 6.0);
	color = mix(color, vec3(0.74, 0.45, 0.15), smoothstep(size, size * 0.6, length(star) / points) * 0.95 * in_sky);
	// The light in the middle.
	color += vec3(2.6, 2.3, 1.7) * exp(-down * down * 16.0) * mix(1.0, 1.5, risen) + vec3(3.0, 2.8, 2.3) * exp(-down * 14.0);
	color *= mix(1.0, 1.12, risen);
	// Under the horizon it falls away into lapis, with fine gold circles far below.
	float below = smoothstep(1.52, 1.98, down);
	float deep = (3.14159 - down) / 0.075;
	float rings = line(fract(deep), 0.5, 0.018) + line(fract(deep * 3.0), 0.5, 0.02) * 0.35;
	vec3 depth = mix(lapis * 2.6, lapis, smoothstep(1.9, 2.6, down)) + vec3(0.85, 0.55, 0.22) * (rings * 0.16 + stars(way, 90.0, 0.10) * 0.9) * smoothstep(1.75, 2.1, down);
	depth += vec3(0.60, 0.40, 0.18) * exp(-(down - 1.52) * 5.5);
	color = mix(color, depth, below);
	// The eye that opens above.
	if (opened > 0.0) {
		float wide = 0.44 * opened;
		float eye = smoothstep(wide + 0.004, wide - 0.004, down);
		vec3 night = mix(lapis * 0.9, vec3(0.03, 0.07, 0.30), smoothstep(wide * 0.2, wide, down));
		night += vec3(1.0, 0.93, 0.80) * (stars(way, 46.0, 0.16) * 2.2 + stars(way, 110.0, 0.12) * 0.9);
		night += vec3(1.9, 1.45, 0.75) * twins(way.xz / max(way.y, 0.1) * vec2(1.0, -1.0));
		color = mix(color, night, eye);
		float hoop = line(down, wide + 0.012, 0.010) * 1.6 + line(down, wide + 0.040, 0.003) + line(down, wide + 0.052, 0.002);
		color = mix(color, vec3(1.9, 1.65, 1.15), clamp(hoop, 0.0, 1.0) * opened);
		float flame = abs(fract(turn / 6.2831853 * 48.0) - 0.5) * 2.0;
		float tongue = smoothstep(0.0, 0.03, (wide + 0.062 + 0.10 * (1.0 - flame) * (0.6 + 0.4 * mod(floor(turn / 6.2831853 * 48.0), 2.0))) - down) * step(wide + 0.055, down);
		color = mix(color, vec3(2.0, 1.75, 1.25), tongue * 0.75 * opened);
	}
	COLOR = color;
}
