// The smoke of 82, worked out along the way from the eye: folds of it, lit by the ember in the knot, by the
// player's lamp and by the day outside. P82Smoke sets the values, the same in every material that shows it.
// Whatever stands in the smoke lays this over itself, and a box round it all paints what lies behind.
#include "res://game/finale/finale_detail.gdshaderinc"

uniform vec3 smoke_base = vec3(0.0); // Where the level stands. All other places are counted from it.
uniform sampler3D smoke_noise : repeat_enable, filter_linear;
uniform float smoke_thick = 1.0;
uniform int smoke_steps = 18;
uniform vec3 smoke_low = vec3(-34.0, -46.0, -56.0);
uniform vec3 smoke_high = vec3(22.0, 15.0, 17.0);
uniform vec3 smoke_knot = vec3(-2.5, 3.5, -16.0);
uniform float smoke_cleared[7]; // By each rope that is drawn out. See P82Smoke.
uniform vec4 smoke_ring = vec4(0.0, 0.0, 0.0, -10.0); // The stroke of the bell: where, and how far it has come.
uniform float smoke_ember = 1.0;
uniform vec3 smoke_lamp = vec3(0.0); // Color of the light in the player's hand.
uniform vec3 smoke_day = vec3(1.0, 0.93, 0.82);
uniform vec3 smoke_sun = vec3(0.74, 0.60, 0.40);
uniform float smoke_seed = 0.0;
uniform vec4 smoke_air = vec4(0.7, 0.8, 0.86, 0.0011); // The haze of the level: its color, and how thick it is.

// Where the smoke is, without its folds: from 0 to 1.
float smoke_body(vec3 p) {
	float past = p.x - 5.5;
	float top = 11.5 - max(past, 0.0) * 1.1 - max(past, 0.0) * max(past, 0.0) * 0.55 + 2.0 * sin(p.z * 0.23);
	float body = min(min((15.2 - p.z + 0.09 * (p.y - 3.0)) * 0.35, (top - p.y) * 0.22), (p.z + 54.0) * 0.2);
	// It pours over the edge and thins out on the way down.
	body = min(body, 1.0 + (p.y + 14.0) * 0.05 * step(0.0, -14.0 - p.y));
	return clamp(body, 0.0, 1.0);
}

float smoke_sector(vec2 way, float middle, float wide) {
	return smoothstep(cos(wide + 0.22), cos(wide - 0.12), dot(way, vec2(sin(middle), cos(middle))));
}

// How much of it is still there: 1 at first, and 0 where a rope has cleared it.
float smoke_left(vec3 p) {
	vec2 out_ = p.xz - smoke_knot.xz;
	float r = length(out_);
	vec2 way = out_ / max(r, 0.01);
	float left = 1.0;
	// First the ground round the knot, then the sky, then side after side. 0 is south, 90 east.
	// What isn't cleared at all is passed over, which changes nothing.
	if (smoke_cleared[0] > 0.0) {
		left *= 1.0 - smoke_cleared[0] * smoothstep(6.6, 4.6, r + max(p.y - 2.6, 0.0) * 0.8) * 0.96;
	}
	float far = 60.0;
	if (smoke_cleared[1] > 0.0) {
		left *= 1.0 - max(smoothstep(4.0, 6.5, p.y) * smoothstep(9.0, 7.0, r), smoke_sector(way, 2.36, 0.42) * smoothstep(1.4, 3.0, r)) * smoothstep(0.0, 7.0, smoke_cleared[1] * far - r);
	}
	if (smoke_cleared[2] > 0.0) {
		left *= 1.0 - smoke_sector(way, 1.57, 0.44) * smoothstep(1.4, 3.0, r) * smoothstep(0.0, 7.0, smoke_cleared[2] * far - r);
	}
	if (smoke_cleared[3] > 0.0) {
		left *= 1.0 - smoke_sector(way, 0.76, 0.46) * smoothstep(1.4, 3.0, r) * smoothstep(0.0, 7.0, smoke_cleared[3] * far - r);
	}
	if (smoke_cleared[4] > 0.0) {
		left *= 1.0 - smoke_sector(way, -0.05, 0.46) * smoothstep(1.4, 3.0, r) * smoothstep(0.0, 7.0, smoke_cleared[4] * far - r);
	}
	if (smoke_cleared[5] > 0.0) {
		left *= 1.0 - smoke_sector(way, -1.25, 0.86) * smoothstep(1.4, 3.0, r) * smoothstep(0.0, 7.0, smoke_cleared[5] * far - r);
	}
	if (smoke_cleared[6] > 0.0) {
		left *= 1.0 - smoothstep(0.0, 9.0, smoke_cleared[6] * 80.0 - r);
	}
	if (smoke_ring.w > -1.0 && smoke_ring.w < 9.0) {
		float bell = distance(p, smoke_ring.xyz);
		left *= 1.0 - 0.9 * smoothstep(smoke_ring.w, smoke_ring.w - 1.6, bell) * clamp(1.0 - smoke_ring.w / 9.0, 0.0, 1.0);
	}
	return left;
}

vec3 smoke_flow(vec3 p) {
	// Along the ground toward the edge, and down over it.
	float over = smoothstep(3.0, 8.0, p.x);
	float t = TIME;
	return vec3((p.x - p.y * over * 0.8 - t * (0.32)) * 0.125, (p.y * (1.0 - over * 0.75) - t * 0.05) * 0.15, (p.z + sin(p.x * 0.3 + t * 0.07) * 0.7) * 0.135) + smoke_seed;
}

// Color in rgb, already as strong as it is thick, and in a how much of what is behind still shows.
vec4 smoke_between(vec3 eye, vec3 to, float grain) {
	eye -= smoke_base;
	to -= smoke_base;
	vec3 way = to - eye;
	float end = length(way);
	way /= max(end, 0.0001);
	vec3 near_ = (smoke_low - eye) / way;
	vec3 far_ = (smoke_high - eye) / way;
	vec3 first = min(near_, far_);
	vec3 last = max(near_, far_);
	float from = max(max(first.x, max(first.y, first.z)), 0.0);
	float until = min(min(last.x, min(last.y, last.z)), end);
	vec3 made_ = vec3(0.0);
	float clearness = 1.0;
	float waded = 0.0; // Meters of smoke so far. Nothing shows through many of them, not even in a gap.
	if (smoke_thick < 0.001 || until <= from) {
		return vec4(0.0, 0.0, 0.0, 1.0);
	}
	float stride = 7.2 / float(smoke_steps);
	float t = from;
	bool low = finale_detail < 0.25;
	float toward = max(dot(way, normalize(smoke_knot - eye)), 0.0);
	float dawn = 0.10 + 0.8 * pow(abs(toward), 5.0) + 2.0 * pow(abs(toward), 40.0);
	for (int i = 0; i < smoke_steps + 16; i++) {
		float next = min(t + stride, until);
		if (i == smoke_steps + 15) {
			next = until;
		}
		float at_ = mix(t, next, 0.48 + 0.04 * grain);
		vec3 p = eye + way * min(at_, t + stride);
		float body = smoke_body(p);
		if (body > 0.001) {
			float left = smoke_left(p);
			vec3 q = smoke_flow(p);
			vec4 n = textureLod(smoke_noise, q, 0.0);
			vec4 fine = textureLod(smoke_noise, q * 2.7 + n.g * 0.15, 0.0);
			float fold = n.r * 0.60 + fine.r * 0.40;
			float solid_ = clamp(body * 1.25 * left, 0.0, 1.0);
			// Folds with clear gaps between them, so that there is depth in it, and a little space round the eye.
			float dense = smoothstep(0.78 - solid_ * 0.38, 1.06 - solid_ * 0.38, fold + 0.10 * solid_) * smoothstep(0.0, 0.12, solid_);
			float amount = (dense * (0.2 + 1.5 * fold) * 1.45 + 0.035 * solid_) * smoke_thick * smoothstep(0.1, 1.9, t + 0.3);
			amount *= mix(0.16, 1.0, smoothstep(2.6, 8.5, distance(p, smoke_knot))); // Thinner in the heat of the knot.
			float gone = 1.0 - exp(-amount * (next - t));
			waded += (next - t) * solid_ * step(0.8, solid_);
			stride *= 1.0 + 3.4 / float(smoke_steps);
			if (low && clearness * gone < 0.003) { // Too little to see how it is lit.
				clearness *= 1.0 - gone;
				if (next >= until) {
					break;
				}
				t = next;
				continue;
			}
			// Relief: the side of a fold that turns to the light.
			vec3 off = p - smoke_knot;
			float outside = exp(-body * 5.5) + 0.75 * (1.0 - left);
			vec3 lit_from = mix(-normalize(off) * 0.9, smoke_sun, clamp(outside * 2.0, 0.0, 1.0));
			float turned = 0.42;
			if (!low || dense > 0.02) { // On Low the thin haze between the folds has none.
				float before = textureLod(smoke_noise, q + lit_from * 0.085, 0.0).r;
				turned = clamp((n.r - before) * (low ? 2.6 * smoothstep(0.02, 0.12, dense) : 2.6) + 0.42, 0.0, 1.0);
			}
			vec3 lit = mix(vec3(0.0012, 0.0008, 0.0022), vec3(0.020, 0.013, 0.020), smoothstep(0.46, 0.80, fold));
			lit = mix(lit, vec3(0.012, 0.006, 0.026), n.g * 0.5);
			lit += vec3(0.085, 0.050, 0.048) * turned * turned * turned * fold;
			lit += smoke_day * outside * (0.03 + 0.62 * turned * turned) * (0.35 + 0.65 * fold);
			// From far off the knot is a red dawn behind the folds.
			lit += vec3(0.95, 0.20, 0.035) * smoke_ember * exp(-length(off) * 0.075) * smoothstep(0.3, 3.0, t) * (0.016 + 2.5 * turned * turned * fold) * dawn;
			float ember = exp(-length(off * vec3(1.0, 0.85, 1.0)) * 0.55) * smoke_ember;
			lit += vec3(1.0, 0.23, 0.045) * ember * (0.05 + 1.7 * turned * fold * fold + 1.9 * fine.b * n.b);
			lit += vec3(0.42, 0.10, 0.04) * n.b * fine.g * 0.10 * smoke_ember; // A dull glow deep in the folds.
			lit += smoke_lamp * exp(-t * 0.45) * (0.004 + 0.45 * turned * turned * turned * fold);
			made_ += clearness * gone * lit;
			clearness *= 1.0 - gone;
			if (low && waded > 8.0) { // What lies farther is hidden anyway: see `shut`.
				break;
			}
			if (clearness < (low ? 0.05 : 0.015)) {
				made_ /= low ? 1.0 - clearness : 1.0; // The little that is left is like what came before it.
				clearness = 0.0;
				break;
			}
		} else {
			next = min(t + max(stride, 1.1), until); // Through clear air in longer steps.
		}
		if (next >= until) {
			break;
		}
		t = next;
	}
	if (low) { // Sooner, and in the color of the smoke before it, or things far inside stand out as dark shapes.
		float closed = smoothstep(4.0, 8.0, waded);
		return vec4(made_ * (1.0 + 0.6 * clearness * closed / max(1.0 - clearness, 0.5)), clearness * (1.0 - closed));
	}
	float shut = smoothstep(5.0, 11.0, waded);
	return vec4(made_ + clearness * shut * vec3(0.004, 0.002, 0.004), clearness * (1.0 - shut));
}

// How dark it is in there for what the sun would have lit.
float smoke_shade(vec3 p) {
	if (smoke_thick < 0.001) {
		return 1.0;
	}
	p -= smoke_base;
	return 1.0 - 0.86 * smoothstep(0.1, 0.8, smoke_body(p)) * smoke_left(p) * min(smoke_thick, 1.0);
}

// The haze between the eye and a thing, less where smoke stands before it. For FOG.
vec4 smoke_haze(float far, float clear_) {
	return vec4(smoke_air.rgb, (1.0 - exp(-far * smoke_air.a)) * clear_);
}

// What the light in the player's hand puts on a thing.
vec3 smoke_lit(vec3 at, vec3 normal, vec3 eye) {
	vec3 to = eye + vec3(0.0, -0.25, 0.0) - at;
	float far = length(to);
	vec3 lamp = smoke_lamp * max(dot(normal, to / max(far, 0.01)) * 0.9 + 0.1, 0.0) * 6.5 / (1.0 + far * far * 0.28);
	// And the glow of the knot along the edges that face it.
	vec3 knot = smoke_knot + smoke_base + vec3(0.0, -0.8, 0.0) - at;
	float lies = length(knot);
	return lamp + vec3(1.0, 0.27, 0.06) * smoke_ember * dot(smoke_lamp, vec3(4.0)) * 1.5 * pow(clamp(dot(normal, knot / lies) * 0.75 + 0.25, 0.0, 1.0), 1.6) * exp(-lies * 0.045);
}

float smoke_grain(vec2 at) {
	return fract(52.9829189 * fract(dot(floor(at), vec2(0.06711056, 0.00583715))));
}
