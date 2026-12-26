// The sky over Purgatorio, for the dome that is drawn and for the sea that mirrors it.
// PurgatorioHeavens sets the values, from "heavens" in the level's look, and scripts can change them.

uniform vec3 high : source_color = vec3(0.10, 0.20, 0.45); // Overhead.
uniform vec3 middle : source_color = vec3(0.30, 0.45, 0.68);
uniform vec3 low : source_color = vec3(0.75, 0.80, 0.85); // At the horizon.
uniform vec3 band : source_color = vec3(1.0, 0.55, 0.35); // At the horizon, on the side of the sun, also while it is below.
uniform float band_bright = 0.0;
uniform float band_high = 0.16;
uniform float bright = 1.0;
uniform vec3 sun_way = vec3(1.0, 0.2, 0.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.75);
uniform float sun_bright = 0.0; // 0 has no disc and no halo.
uniform vec3 moon_way = vec3(1.0, 0.1, 0.0);
uniform vec3 moon_color : source_color = vec3(1.0, 0.95, 0.84);
uniform float moon_bright = 0.0;
uniform float moon_size = 0.03; // Half its width, in radians. The real one has 0.0045.
uniform float moon_phase = 1.0; // 0 new, 1 full.
uniform float stars = 0.0;
uniform float four_stars = 0.0; // The four that nobody saw but the first people.
uniform vec3 four_way = vec3(1.0, 0.45, 0.35);
uniform float cirrus = 0.4; // How much of the high torn cloud there is.
uniform float heaps = 0.4; // And of the bank along the horizon.
uniform float heaps_high = 0.13;
uniform float deck = 0.0; // A low gray ceiling in rolls. It breaks up between 1 and 0.
uniform vec3 cloud_light : source_color = vec3(1.0, 0.95, 0.9);
uniform vec3 cloud_shade : source_color = vec3(0.5, 0.55, 0.66);
uniform float drift = 1.0;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D moon_face : source_color, repeat_enable, filter_linear_mipmap;

#include "res://game/finale/finale_detail.gdshaderinc"

float sky_grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 sky_stars(vec3 way) {
	vec3 result = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		vec3 p = way * (i == 0 ? 90.0 : 190.0);
		vec3 cell = floor(p);
		float chance = sky_grain(cell + float(i) * 57.0);
		if (chance < (i == 0 ? 0.94 : 0.9)) {
			continue; // Most cells are empty.
		}
		vec3 at = cell + 0.5 + (vec3(sky_grain(cell + 11.0), sky_grain(cell + 23.0), sky_grain(cell + 37.0)) - 0.5) * 0.5;
		float far = distance(p, at);
		float big = step(i == 0 ? 0.94 : 0.9, chance) * fract(chance * 731.0);
		float twinkle = 0.8 + 0.2 * sin(TIME * (1.0 + 3.0 * fract(chance * 97.0)) + chance * 600.0);
		result += mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.68), fract(chance * 313.0)) * smoothstep(0.3, 0.0, far) * big * big * twinkle * (i == 0 ? 2.6 : 1.2);
	}
	return result;
}

// A star the eye goes to, with fine rays.
float sky_great_star(vec3 way, vec3 at, float turn) {
	vec3 side = normalize(cross(at, vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
	vec3 up = cross(side, at);
	vec2 q = vec2(dot(way, side), dot(way, up)) * 260.0;
	float front = step(0.0, dot(way, at));
	float r = length(q);
	q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
	float rays = exp(-abs(q.x) * 5.0 - abs(q.y) * 0.9) + exp(-abs(q.y) * 5.0 - abs(q.x) * 0.9);
	return front * (exp(-r * r * 6.0) * 5.0 + rays * 0.9 + exp(-r * 1.1) * 0.35);
}

// The colors without clouds, stars or discs: also what far things fade into.
vec3 sky_air(vec3 way) {
	float up = max(way.y, 0.0);
	vec3 color = mix(low, middle, smoothstep(0.0, 0.30, pow(abs(up), 0.8)));
	color = mix(color, high, smoothstep(0.12, 0.85, up));
	vec2 flat_sun = normalize(sun_way.xz + vec2(0.0001));
	float toward = dot(normalize(way.xz + vec2(0.0001)), flat_sun) * 0.5 + 0.5;
	color += band * band_bright * exp(-up / band_high) * (0.12 + 0.88 * pow(abs(toward), 3.0));
	return color * bright;
}

// `fine` is 1 for the dome, and 0 for the sea, which mirrors only what can be made out on waves.
vec3 purgatorio_sky(vec3 way, float fine) {
	vec3 color = sky_air(way);
	vec3 sun = normalize(sun_way);
	vec3 moon = normalize(moon_way);
	float to_sun = max(dot(way, sun), 0.0);
	float to_moon = max(dot(way, moon), 0.0);
	float over = smoothstep(-0.004, 0.02, way.y);
	color += sun_color * sun_bright * (pow(abs(to_sun), 6.0) * 0.10 + pow(abs(to_sun), 60.0) * 0.22 + pow(abs(to_sun), 700.0) * 0.8);
	color += moon_color * moon_bright * (pow(abs(to_moon), 14.0) * 0.05 + pow(abs(to_moon), 160.0) * 0.14);
	if (fine > 0.5) {
		if (stars > 0.0) {
			color += sky_stars(way) * stars * smoothstep(0.0, 0.25, way.y);
		}
		vec3 middle_star = normalize(four_way);
		if (four_stars > 0.0 && dot(way, middle_star) > 0.93) { // Their rays end long before that.
			vec3 side = normalize(cross(middle_star, vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
			vec3 up = cross(side, middle_star);
			float four = sky_great_star(way, normalize(middle_star + up * 0.105), 0.1) + sky_great_star(way, normalize(middle_star - up * 0.12 + side * 0.012), 0.3) * 1.1
					+ sky_great_star(way, normalize(middle_star - side * 0.075 + up * 0.018), 0.2) * 0.9 + sky_great_star(way, normalize(middle_star + side * 0.082 + up * 0.03), 0.0) * 0.85;
			color += vec3(0.82, 0.9, 1.0) * four * four_stars * (0.93 + 0.07 * sin(TIME * 1.7 + way.x * 400.0));
		}
		color += sun_color * sun_bright * 14.0 * smoothstep(0.99985, 0.99993, to_sun) * over;
	}
	vec3 lamp = sun_bright > 0.01 || moon_bright <= 0.01 ? sun : moon;
	float near_lamp = max(dot(way, lamp), 0.0);
	// The moon lies behind the clouds, but in front of the stars.
	if (moon_bright > 0.0 && to_moon > cos(moon_size * 1.1)) {
		vec3 side = normalize(cross(moon, vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
		vec3 up = cross(side, moon);
		vec2 q = vec2(dot(way, side), dot(way, up)) / sin(moon_size);
		float r = length(q);
		float disc = smoothstep(1.0, 1.0 - 0.02 - fwidth(r), r);
		vec3 ball = vec3(q, sqrt(max(1.0 - r * r, 0.0)));
		float turn = (1.0 - moon_phase) * PI;
		float lit = smoothstep(-0.08, 0.14, dot(ball, vec3(sin(turn), 0.0, cos(turn))));
		vec3 face = texture(moon_face, vec2(0.5 + atan(ball.x, ball.z) / TAU, 0.5 - asin(clamp(ball.y, -1.0, 1.0)) / PI)).rgb;
		vec3 shown = moon_color * mix(0.42, 1.25, smoothstep(0.12, 0.75, dot(face, vec3(0.333)))) * (0.75 + 0.25 * ball.z);
		color = mix(color, shown * moon_bright * mix(0.05, 1.0, lit) + sky_air(way) * 0.35, disc * over);
	}
	float t = TIME * 0.0006 * drift;
	// On Low the clouds are read fewer times: without what bends and frays them, and for the sea, once.
	bool sparing = finale_detail < 0.25;
	if (cirrus > 0.0 && way.y > 0.0) {
		vec2 p = way.xz / (way.y + 0.16) * vec2(0.11, 0.20);
		vec2 bent = p;
		if (!sparing || fine > 0.5) {
			bent += (texture(clouds, p * 0.6 - t).rb - 0.5) * 0.12;
		}
		float thick = texture(clouds, bent + vec2(t, t * 0.4)).r * 0.66;
		if (fine < 0.5) {
			thick += 0.12;
		} else if (sparing) {
			thick += texture(clouds, bent * 2.7 + vec2(t * 2.0, 0.0)).r * 0.24 + 0.05;
		} else {
			thick += texture(clouds, bent * 2.7 + vec2(t * 2.0, 0.0)).r * 0.24 + texture(clouds, bent * 6.1).b * 0.10;
		}
		float much = smoothstep(1.0 - cirrus * 0.78, 1.32 - cirrus * 0.62, thick + 0.12) * smoothstep(0.0, 0.16, way.y);
		vec3 lit = mix(cloud_shade, cloud_light, clamp(0.35 + 0.75 * pow(abs(near_lamp), 2.0) + (1.0 - thick) * 0.3, 0.0, 1.0));
		lit += (sun_color * sun_bright + moon_color * moon_bright * 0.4) * pow(abs(near_lamp), 18.0) * (1.0 - much) * 0.6;
		color = mix(color, lit * bright, much * 0.88);
	}
	if (deck > 0.0 && way.y > 0.0) {
		vec2 p = way.xz / (way.y + 0.13) * mat2(vec2(0.15, 0.06), vec2(-0.08, 0.19)) + t * 1.6;
		if (!sparing) {
			p += (texture(clouds, p * 0.45 + t).rg - 0.5) * 0.05;
		}
		vec2 to_lamp = normalize(lamp.xz + vec2(0.0001)) * mat2(vec2(0.15, 0.06), vec2(-0.08, 0.19)) * 0.15;
		float roll = texture(clouds, p).g * 0.62;
		float beyond = texture(clouds, p + to_lamp).g * 0.62;
		if (sparing && fine < 0.5) {
			roll += 0.13;
			beyond += 0.13;
		} else if (sparing) { // The finer rolls darken nothing beyond themselves.
			float small = texture(clouds, p * 2.7 + 0.4).g * 0.26;
			roll += small;
			beyond += mix(small, 0.13, 0.5);
		} else {
			roll += texture(clouds, p * 2.7 + 0.4).g * 0.26;
			beyond += texture(clouds, (p + to_lamp) * 2.7 + 0.4).g * 0.26;
		}
		float thick = roll;
		if (fine > 0.5 && !sparing) {
			thick += texture(clouds, p * 3.1).r * 0.30 - 0.15;
		}
		float much = smoothstep(0.0, 0.30, thick - (1.0 - deck) * 1.0 + deck * 0.12);
		float relief = clamp(0.62 + (roll - beyond) * 2.4 - (thick - 0.42) * 1.5, 0.0, 1.0);
		vec3 lit = mix(cloud_shade * 0.80, cloud_light, relief);
		lit += sun_color * sun_bright * (pow(abs(near_lamp), 40.0) * 0.8 + pow(abs(near_lamp), 7.0) * 0.16) * clamp(1.25 - thick * 1.5, 0.0, 1.0);
		color = mix(color, lit * bright, much * 0.94 * smoothstep(0.01, 0.17, way.y));
	}
	if (heaps > 0.0 && way.y > -0.01 && way.y < heaps_high * 2.2) {
		float round_ = atan(way.z, way.x) / TAU;
		vec2 p = vec2(round_ * 5.0 + t * 1.5, way.y * 2.4);
		float mass = texture(clouds, vec2(round_ * 2.0 + t, 0.37)).r; // Some stand higher than others.
		float body = texture(clouds, p).g * 0.62 + texture(clouds, p * 2.9 + 0.3).g * 0.28 + (sparing ? 0.05 : texture(clouds, p * 7.0).b * 0.1);
		float crest = way.y / heaps_high;
		float much = smoothstep(0.0, 0.10 + 0.1 * crest, body * (0.35 + mass) * 1.15 - crest * 0.8 - (1.0 - heaps) * 0.55);
		vec2 to_lamp = vec2((lamp.x * way.z - lamp.z * way.x) * -0.012, 0.02);
		float behind = texture(clouds, p + to_lamp).g;
		float relief = clamp(0.45 + (body - behind) * 1.6 + crest * 0.35, 0.0, 1.0);
		vec3 lit = mix(cloud_shade, cloud_light, relief) + (sun_color * sun_bright + band * band_bright * 0.4) * pow(abs(near_lamp), 24.0) * (1.0 - much * 0.7) * 0.9;
		// They sink into the air near the horizon.
		color = mix(color, mix(sky_air(way), lit * bright, smoothstep(-0.01, 0.05, way.y) * 0.85), much);
	}
	return color;
}
