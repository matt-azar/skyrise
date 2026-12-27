// Red porphyry and garnet, rough where it is broken and polished where it is laid. Gold is where the
// points' alpha is 1, and in the circles let into the floor, which are drawn here so that they are exact.
// Low defines LOW, which leaves out what hardly shows there.
#include "d91_cross.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D rock_color : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(0.36, 0.045, 0.06, 1.0); // Garnet.
uniform vec4 second_tint : source_color = vec4(0.16, 0.012, 0.035, 1.0); // Wine, in its clouds.
uniform vec3 gold : source_color = vec3(0.95, 0.6, 0.2);
uniform float meters = 5.0;
uniform float depth = 1.0;
uniform float bright = 1.0;
uniform float shine = 0.0; // 1 is polished.
uniform float laid = 0.0; // 1 has the joints and circles of the bowl.
uniform vec2 seen = vec2(0.0);

varying vec3 place;
varying vec3 facing;

vec3 grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float cloud(vec3 p) {
#ifdef LOW
	return grain_read_3(p);
#else
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i).x, grain(floor(i + vec3(1, 0, 0) + 0.5)).x, f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)).x, grain(floor(i + vec3(1, 1, 0) + 0.5)).x, f.x), f.y);
	float high = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)).x, grain(floor(i + vec3(1, 0, 1) + 0.5)).x, f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)).x, grain(floor(i + vec3(1, 1, 1) + 0.5)).x, f.x), f.y);
	return mix(low, high, f.z);
#endif
}

// A line of a width in meters that stays smooth far away, where it fades and does not break up.
float line(float off, float half_wide) {
	float soft = max(fwidth(off), 0.004);
	return smoothstep(half_wide + soft, half_wide - soft * 0.5, abs(off)) * clamp(half_wide * 2.6 / soft, 0.0, 1.0);
}

// Below are the beams for Low, with less work than in d91_cross. Their places are the same.
const vec3 LOWER = vec3(0.0, -0.53631, 0.84402); // The way from KNEE to FOOT,
const float LOWER_LONG = 34.1223; // and how far it is.

// `w` is the place seen from the beam's start. The beam runs `along` from `least` to `size`.
float mirrored_on_low(vec3 w, vec3 way, vec3 along, float least, float size, float rough) {
	float bend = dot(way, along);
	float e = dot(along, w);
	float t = max((bend * e - dot(way, w)) / max(1.0 - bend * bend, 0.001), 0.0);
	float s = clamp(e + t * bend, least, size);
	t = max(dot(along * s - w, way), 0.0);
	vec3 off = w + way * t - along * s;
	float broad = 1.1 + t * rough;
	float thin = 1.0 / (broad * broad);
	float left = max(1.0 - abs(s) / size, 0.0);
	float both = least < 0.0 ? 1.0 + exp(-s * s * thin) : 1.0; // Two arms in one, which add up where they meet.
	return exp(-dot(off, off) * thin) * both * 0.75 / broad * left * sqrt(max(left, 0.0)) * smoothstep(0.0, 0.6, t);
}

float mirrored_cross_on_low(vec3 at, vec3 way, float rough) {
	vec3 p = at - cross_at.xyz;
	float far = cross_at.w;
	return mirrored_on_low(p, way, vec3(1.0, 0.0, 0.0), -far, far, rough) + mirrored_on_low(p, way, vec3(0.0, 1.0, 0.0), 0.0, far, rough)
			+ mirrored_on_low(p - KNEE, way, LOWER, 0.0, LOWER_LONG, rough) * 0.35;
}

float from_near(vec3 way, vec3 n) {
	float far2 = dot(way, way);
	return clamp(dot(n, way) / sqrt(max(far2, 0.0001)) * 0.8 + 0.2, 0.0, 1.0) / (1.0 + far2 * 0.012);
}

vec3 beside_cross_on_low(vec3 at, vec3 n) {
	vec3 p = at - cross_at.xyz;
	float far = cross_at.w;
	vec3 lower = KNEE + LOWER * clamp(dot(p - KNEE, LOWER), 0.0, LOWER_LONG * 0.9);
	return cross_light * cross_energy * 0.72 * (from_near(lower - p, n) + from_near(vec3(clamp(p.x, -far, far * 0.8), 0.0, 0.0) - p, n) * 0.8
			+ from_near(vec3(0.0, clamp(p.y, 0.0, far * 0.9), 0.0) - p, n) * 0.7);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
#ifdef LOW
	const bool is_low = true;
#else
	const bool is_low = false;
#endif
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	vec3 p = place / meters;
	float high = place.y - cross_at.y + 19.4; // Above the bowl.
	float far = distance(CAMERA_POSITION_WORLD, place);
	// Low takes the picture's middle gray, because it is dark and even and hardly shows in the stone. Laid stone is
	// so smooth that its bumps don't show either.
	vec3 near = vec3(0.051);
	vec3 wide = vec3(0.051);
	vec3 bump = vec3(0.0);
	if (!is_low) {
		near = three(rock_color, p, w);
		wide = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	}
	bvec3 shown = sides_shown(w);
	if (!is_low) {
		bump = three_bump_of(rock_normal, p, w, shown);
	} else if (depth > 0.25 && far < 90.0) { // Farther off they are finer than the screen.
		bump = three_bump_of(rock_normal, p, w, shown) * smoothstep(90.0, 60.0, far);
	}

	// Porphyry: a dark ground in clouds, with pale crystals in it, fine and coarse.
	float small = 0.5; // The smallest clouds. On Low they are only near.
	float small_shown = is_low ? smoothstep(28.0, 16.0, far) : 1.0;
	if (small_shown > 0.0) {
		small = cloud(place * 5.1);
		if (is_low) {
			small = mix(0.5, small, small_shown);
		}
	}
	float soft = cloud(place * 0.31) * 0.55 + cloud(place * 1.3 + 7.0) * 0.3 + small * 0.15;
	float gray = dot(near, vec3(0.333));
	vec3 stone = mix(second_tint.rgb, tint.rgb, smoothstep(0.3, 0.68, soft)) * mix(vec3(0.6), vec3(1.5), dot(wide, vec3(0.333))) * mix(1.0, 0.25 + 1.6 * smoothstep(0.15, 0.75, gray), 1.0 - shine * 0.75) * bright;
	stone = mix(stone, stone * vec3(1.35, 0.75, 1.3), smoothstep(0.55, 0.8, cloud(place * 0.13 + 3.0))); // Some of it is nearer to plum.
	// The crystals. Low first asks if they are large enough to be seen.
	float crystals_shown = is_low ? clamp(1.15 - length(fwidth(place)) * 165.0, 0.0, 1.0) : 1.0;
	if (crystals_shown > 0.0) {
		vec3 q = place * 44.0 + (cloud(place * 9.0) - 0.5) * 1.5;
		if (!is_low) {
			crystals_shown = clamp(1.15 - length(fwidth(q)) * 3.5, 0.0, 1.0);
		}
		vec3 own = grain(floor(q));
		vec3 inside = abs(fract(q) - 0.5 - (own - 0.5) * 0.4);
		float crystal = step(0.78, own.x) * smoothstep(0.34, 0.2, length(inside * mix(vec3(0.8), vec3(1.6), own.zxy))) * crystals_shown;
		stone = mix(stone, mix(vec3(0.5, 0.2, 0.2), vec3(0.75, 0.5, 0.45), own.y), crystal * 0.17);
	}
	stone += tint.rgb * 0.07 * clamp(far * 0.13 - 0.25, 0.0, 1.0); // From afar the crystals only lighten it.

	float leaf = smoothstep(0.35, 0.65, COLOR.a);
	float joint = 0.0;
	float plate = 0.5;
	if (laid > 0.5) {
		vec2 flat_ = place.xz - cross_at.xz;
		float r = length(flat_);
		float a = atan(flat_.x, flat_.y);
		if (r > 37.0) {
			float beside = min(abs(flat_.x), abs(flat_.y));
			if (!is_low || beside < 3.0) { // Low leaves out the marks that are too far off to reach here, also below.
				leaf = max(leaf, max(line(beside - 0.95, 0.03), line(beside - 1.06, 0.012)));
			}
		}
		if (n.y > 0.7) {
			// Slabs laid in rings, fewer toward the middle.
			float rings = r < 37.0 ? 2.0 : 1.36;
			float ring = floor(r / rings);
			float parts = r < 6.0 ? 16.0 : floor(ring * rings * 6.283 / 2.6 / 4.0) * 4.0 + 4.0;
			float turn = a / 6.2832 * parts + (mod(ring, 2.0) < 0.5 ? 0.0 : 0.5);
			plate = grain(vec3(ring, floor(turn), 3.0)).x;
			joint = max(line((fract(turn + 0.5) - 0.5) * 6.2832 * r / parts, 0.011), high < 0.05 || r < 5.0 ? line((fract(r / rings + 0.5) - 0.5) * rings, 0.011) : 0.0);
			float inlay = 0.0;
			if (high < 0.05) {
				// The sign of the place: a circle of three lines, with pearls between them, and its quadrants.
				if (!is_low || abs(r - 34.0) < 4.0) {
					inlay = max(line(r - 34.0, 0.14), max(line(r - 35.6, 0.05), line(r - 32.4, 0.05)));
					float pearl = a / 6.2832 * 144.0;
					inlay = max(inlay, line(length(vec2((fract(pearl) - 0.5) * 6.2832 * r / 144.0, r - 34.8)) - 0.24, 0.035));
					inlay = max(inlay, line(length(vec2((fract(pearl) - 0.5) * 6.2832 * r / 144.0, r - 33.2)) - 0.24, 0.035));
				}
				float arm = min(abs(flat_.x), abs(flat_.y));
				if (r < 32.4 && (!is_low || arm < 2.5)) {
					inlay = max(inlay, max(line(arm - 0.55, 0.05), line(arm, 0.02)));
					// Small crosses along them.
					float along = max(abs(flat_.x), abs(flat_.y));
					vec2 cell = vec2(arm, (fract(along / 1.4) - 0.5) * 1.4);
					inlay = max(inlay, line(abs(cell.x) + abs(cell.y) - 0.3, 0.028));
				}
				// Thin circles that meet, as a pair of compasses draws them.
				vec2 d = abs(flat_);
				if (r < 32.4 && arm > 0.55 && (!is_low || length(d - vec2(16.5)) < 12.0))
					inlay = max(inlay, max(line(length(d - vec2(16.5)) - 9.0, 0.035), max(line(length(d - vec2(16.5)) - 9.6, 0.02), line(length(d - vec2(16.5)) - 3.0, 0.03))));
			} else if (r > 37.0) {
				// The quadrants go on up the long steps, and the way in from the gate with them.
				float arm = min(abs(flat_.x), abs(flat_.y));
				vec2 cell = vec2(arm, (fract(r / 2.04 + 0.13) - 0.5) * 2.04);
				if (!is_low || arm < 2.5) {
					inlay = max(line(length(cell) - 0.42, 0.022), line(length(cell) - 0.12, 0.04));
				}
			} else if (r < 5.2) {
				inlay = max(line(r - 4.3, 0.045), max(line(r - 4.05, 0.015), max(line(r - 1.5, 0.03), line(r - 0.25, 0.03))));
				float arm = min(abs(flat_.x), abs(flat_.y));
				inlay = max(inlay, r < 4.05 && r > 1.5 ? max(line(arm - 0.3, 0.018), line(arm - 0.36, 0.008)) : 0.0);
				float ray = (fract(a / 6.2832 * 32.0) - 0.5) * 6.2832 * r / 32.0;
				inlay = max(inlay, r < 1.5 && r > 0.25 ? line(ray, 0.02 * (1.6 - r)) : 0.0);
				vec2 d = abs(flat_) - vec2(2.05);
				inlay = max(inlay, r < 4.05 && arm > 0.36 ? max(line(length(d) - 0.72, 0.016), line(length(d) - 0.2, 0.014)) : 0.0);
			}
			leaf = max(leaf, inlay);
		}
	}
	stone *= mix(1.0, 0.72 + 0.6 * plate, laid * smoothstep(80.0, 20.0, far) * 0.8);
	float metal = clamp(leaf + (gray - 0.45) * 0.25 * step(0.02, leaf), 0.0, 1.0);
	vec3 color = mix(stone * (1.0 - joint * 0.7), gold * (0.75 + 0.5 * soft), metal);
	vec3 bent = normalize(n + bump * depth * mix(1.0, 0.3, metal));

	vec2 reaches = max(COLOR.gb, seen);
	if (shine < 0.05) { // The broken rock lies in beds, wine under garnet under rose.
		float bed = high * 0.42 + cloud(place * 0.22) * 1.6 + (gray - 0.5) * 0.8;
		float which = grain(vec3(floor(bed), 7.0, 1.0)).x;
		color = mix(color, color * mix(vec3(0.5, 0.45, 0.85), vec3(1.35, 1.7, 1.5), which), 0.75 * smoothstep(0.0, 0.25, fract(bed)) * smoothstep(1.0, 0.9, fract(bed)));
	}
	vec3 light = finale_light(place, bent, COLOR.r, reaches, 0.15);
	// What the beams don't reach is blue.
	light += vec3(0.05, 0.09, 0.3) * (1.0 - reaches.x) * COLOR.r * 1.5;
	vec3 beside_us = vec3(0.0);
	if (is_low) {
		beside_us = beside_cross_on_low(place, bent);
	} else {
		beside_us = beside_cross(place, bent);
	}
	light += beside_us * COLOR.r * mix(0.6, 1.0, reaches.x) * 3.4;
	light += vec3(0.95, 0.6, 0.7) * laid * smoothstep(0.6, 0.2, n.y) * COLOR.r; // The front of a step is seen, not only its edge.
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	float facing_us = clamp(dot(bent, view), 0.0, 1.0);
	float polish = max(shine, metal * 0.8);
	float fresnel = 0.0;
	vec3 mirror = vec3(0.0);
	if (!is_low || polish > 0.01) { // Broken rock mirrors nothing.
		vec3 smooth_ = normalize(n + bump * depth * 0.25 + (plate - 0.5) * 0.012 * vec3(1.0, 0.0, 0.7));
		vec3 bounced = reflect(-view, smooth_);
		fresnel = mix(0.045, 1.0, pow(1.0 - clamp(dot(smooth_, view), 0.0, 1.0), 5.0));
		float cross_ = 0.0;
		if (is_low) {
			cross_ = mirrored_cross_on_low(place, bounced, mix(0.4, 0.03, shine));
		} else {
			cross_ = mirrored_cross(place, bounced, mix(0.4, 0.03, shine));
		}
		mirror = cross_light * cross_ * cross_energy * 6.0 + mix(finale_ground.rgb * 0.6, finale_sky.rgb * 1.3, smoothstep(-0.1, 0.8, bounced.y));
		// The horizon's rose lies in the floor too.
		mirror += finale_key_b_color.rgb * 0.22 * smoothstep(0.35, 0.0, abs(bounced.y)) * smoothstep(-0.3, -1.0, bounced.z);
	}
	float ran = 0.0;
	if (!is_low || wave > -9.0) { // Until it runs, it is nowhere.
		ran = passing_wave(place);
	}
	vec3 seen_as = color * light * mix(1.0, 0.55, metal)
			+ mirror * mix(vec3(1.0, 0.8, 0.78) * mix(fresnel, 0.5 * fresnel + 0.02, 1.0 - shine), gold * 0.75, metal) * polish * COLOR.r
			+ (color * 2.2 + cross_light * 0.05 + gold * metal) * ran * COLOR.r * (0.4 + 0.6 * max(dot(bent, normalize(cross_at.xyz - place)), 0.0));
	// White dust lies on the way up, under the lower beam.
	float on_way = step(1.5, place.z) * smoothstep(50.0, 24.0, place.z) * laid * step(-0.5, high);
	float dust = 0.0;
	if (!is_low || on_way > 0.0) {
		dust = (exp(-place.x * place.x * 0.42) + 0.22 * exp(-place.x * place.x * 0.05)) * on_way * max(n.y, 0.5);
	}
	// The arms lay a pale pool on the floor below them, and an edge of white on rock that turns to them.
	vec2 plan = place.xz - cross_at.xz;
	float pool = 0.0;
	if (!is_low || laid > 0.0) {
		pool = (exp(-plan.y * plan.y / 60.0) * exp(-plan.x * plan.x / 1700.0) + 0.7 * exp(-dot(plan, plan) / 900.0)) * smoothstep(0.5, 1.0, n.y) * laid * step(high, 6.0);
	}
	seen_as += mix(cross_light, vec3(1.0, 0.6, 0.55), 0.5) * cross_energy * pool * (0.08 + 0.1 * soft) * COLOR.r * (1.0 - metal * 0.5);
	float edge = 0.0;
	if (!is_low || laid < 1.0) {
		edge = pow(abs(1.0 - facing_us), 2.5) * smoothstep(-0.2, 0.6, dot(bent, normalize(cross_at.xyz - place))) * (1.0 - laid) * (1.0 - shine);
	}
	seen_as += cross_light * cross_energy * edge * COLOR.r * reaches.x * 0.5 / (1.0 + dot(plan, plan) * 0.0002);
	if (!is_low || dust > 0.0) {
		seen_as += cross_light * cross_energy * dust * (0.13 + 0.12 * soft + 0.3 * step(0.86, grain(floor(place * 190.0)).x) * clamp(1.4 - far * 0.35, 0.0, 1.0)) * (1.0 - metal * 0.4);
	}
#ifdef LOW
	ALBEDO = seen_as + color * mix(1.0, 0.35, metal) * finale_sky.rgb * COLOR.r; // What the air would add.
#else
	ALBEDO = color * mix(1.0, 0.35, metal);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.85, 0.3, polish);
	SPECULAR = 0.2;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = seen_as;
#endif
}
