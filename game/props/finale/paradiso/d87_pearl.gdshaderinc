// Mother of pearl, for everything on 87 that is part of the shell. Places are in the floor's own meters.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

const vec3 PEARL_GOLD = vec3(0.95, 0.45, 0.075);
const vec3 PEARL_LAPIS = vec3(0.012, 0.03, 0.17);

float pearl_chance(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float pearl_cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(pearl_chance(i), pearl_chance(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(pearl_chance(floor(i + vec3(0, 1, 0) + 0.5)), pearl_chance(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(pearl_chance(floor(i + vec3(0, 0, 1) + 0.5)), pearl_chance(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(pearl_chance(floor(i + vec3(0, 1, 1) + 0.5)), pearl_chance(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

// The middle of the leaning pearl at a height, as in tools/finale/land/d87.py.
float pearl_axis(float y) {
	return 15.0 + 0.25 * y;
}

float pearl_angle(vec3 p) {
	return atan(p.x, p.z - pearl_axis(p.y));
}

float pearl_growth(float a, float y) {
	return (y + 2.0 * sin(a + 0.5) + 0.7 * sin(3.0 * a + 1.0) + 0.35 * sin(5.0 * a + 0.5)) / 5.2;
}

// How much of the light from the opening comes past the gallery.
float pearl_reach(vec3 p) {
	if (p.y > 25.0) {
		return 1.0;
	}
	vec3 way = vec3(0.0, 40.0, 25.0) - p;
	vec2 through = p.xz + way.xz * ((25.3 - p.y) / way.y) - vec2(0.0, 21.4);
	return smoothstep(13.6, 8.6, length(through)) * 0.96 + 0.04;
}

// A line of a width in meters that fades rather than flickers when it gets thinner than a dot.
float pearl_line(float x, float every, float wide) {
	float f = abs(fract(x / every + 0.5) - 0.5) * every;
	float dot_ = fwidth(x);
	return smoothstep(wide + dot_, wide, f) * clamp(wide * 2.0 / max(dot_, 0.0001), 0.0, 1.0) * smoothstep(every * 0.6, every * 0.25, dot_);
}

// The thin lines of growth. x is the light one, y the shade beside it, z a chance for each band.
vec3 pearl_lines(vec3 p, float s) {
	float warp = pearl_cloud(p * 0.33) * 1.5 + 0.16;
	float waver = 0.025;
	if (finale_detail > 0.25) {
		warp += pearl_cloud(p * 1.3 + 7.0) * 0.32 - 0.16;
	}
	if (finale_detail > 0.75) {
		waver = pearl_cloud(p * 4.0) * 0.05;
	}
	float x = s * 5.2 + warp;
	float broad = pearl_line(x, 0.46, 0.011);
	float shade = pearl_line(x - 0.03, 0.46, 0.03);
	float fine = pearl_line(x + waver, 0.092, 0.005);
	return vec3(broad + fine * 0.35, shade * 0.6 + fine * 0.15, pearl_chance(vec3(floor(x / 0.46 + 0.5), 3.0, 1.0)));
}

// What a thin film does with white light: it moves with the eye and with the thickness.
vec3 pearl_film(vec3 p, float facing, float band) {
	float thick = pearl_cloud(p * 0.11 + vec3(0.0, TIME * 0.012, 0.0)) * 2.1 + 0.25 + band * 0.16;
	if (finale_detail > 0.25) {
		thick += pearl_cloud(p * 0.5 + 3.0) * 0.5 - 0.25;
	}
	float phase = thick + (1.0 - facing) * 1.35;
	vec3 tint = 0.5 + 0.5 * cos(6.2832 * (phase + vec3(0.0, 0.36, 0.64)));
	return mix(vec3(dot(tint, vec3(0.333))), tint, 0.9);
}

// Everything together. `n` is the bent normal, `wall` that of the shell itself.
vec3 pearl(vec3 p, vec3 at, vec3 n, vec3 wall, vec3 view, float open, float reach, vec3 lines, float strength) {
	float facing = clamp(dot(wall, view), 0.0, 1.0);
	vec3 film = pearl_film(p, facing, lines.z);
	vec3 stone = vec3(0.8, 0.81, 0.83) * mix(0.9, 1.06, lines.z);
	// The colors come and go in drifts, and most where the eye grazes.
	float drift = (0.25 + 0.75 * smoothstep(0.3, 0.7, pearl_cloud(p * 0.16 + vec3(TIME * 0.01, 4.0, 0.0)))) * (0.6 + 0.4 * (1.0 - facing));
	stone = mix(stone, stone * (0.45 + 1.1 * film), strength * drift);
	stone *= 1.0 + lines.x * 0.32 - lines.y * 0.3;
	vec3 light = finale_light(at, n, open, vec2(reach, 0.0), 0.12);
	light *= mix(vec3(0.42, 0.5, 0.85), vec3(1.0), smoothstep(-21.0, 6.0, p.y));
	vec3 way = normalize(finale_key_a.xyz - at);
	float gloss = pow(max(dot(n, normalize(view + way)), 0.0), 18.0) * reach;
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 2.5);
	vec3 sheen = (film * 0.75 + 0.25) * (finale_sky.rgb * edge * 0.8 * open + finale_key_a_color.rgb * gloss * 0.16);
	return stone * light + sheen;
}

vec3 pearl_gilt(vec3 p, vec3 at, vec3 n, vec3 view, float reach, float leaf) {
	vec3 q = p / leaf; // Beaten by hand: shallow dents that run into one another.
	vec3 own = 0.5 + 0.5 * sin(q.yzx * 1.7 + 1.3 * sin(q.zxy * 1.1 + q.yzx * 0.6));
	float soft = clamp(1.4 - length(fwidth(p)) / leaf * 1.5, 0.0, 1.0);
	vec3 bent = normalize(n + (own - 0.5) * 0.16 * soft);
	vec3 way = normalize(finale_key_a.xyz - at);
	float spot = pow(max(dot(bent, normalize(view + way)), 0.0), 9.0) * reach;
	vec3 mirrored = mix(finale_ground.rgb * 0.7, finale_sky.rgb * 1.5, smoothstep(-0.4, 0.7, reflect(-view, bent).y));
	return PEARL_GOLD * mix(0.92, 1.08, own.x * soft + 0.5 * (1.0 - soft)) * (mirrored + finale_light(at, bent, 1.0, vec2(reach, 0.0), 0.4) * 0.45 + finale_key_a_color.rgb * spot * 0.5);
}

// A painted star with eight points, `r` from 0 at its middle to 1 at its tips.
float pearl_star(vec2 q, float points) {
	float a = atan(q.y, q.x);
	float r = length(q);
	float tip = pow(abs(cos(a * points * 0.5)), 3.0) * 0.72 + 0.28;
	float soft = fwidth(r) + 0.02;
	return smoothstep(tip * 0.9 + soft, tip * 0.9 - soft, r);
}
