shader_type spatial;
// The open sea of the chase. One opaque sheet that follows the boat.
//
// The waves are the same sums as in MobyChaseWorld.height, so things can float on them.
// Whatever is below the surface isn't seen through it: the white whale's shape down there
// is worked out here, from the way light bends on its way to him.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

#include "chase_air.gdshaderinc"

const int WAVES = 6;
const int FOAMS = 32;
const int SWELLS = 4;

uniform sampler2D detail : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 waves[WAVES]; // Way x and z, radians for each metre, height
uniform float speeds[WAVES]; // Radians a second
uniform float steep = 0.7;
uniform float clock = 0.0;
uniform vec3 deep : source_color = vec3(0.005, 0.05, 0.11);
uniform vec3 thin : source_color = vec3(0.02, 0.32, 0.36);
uniform vec3 foam_color : source_color = vec3(0.9, 0.95, 0.96);
uniform float caps = 0.3; // How readily crests break
uniform float ripple = 1.0;
uniform float haze = 700.0; // Metres until the sea is lost in the sky
uniform vec4 foams[FOAMS]; // x, z, reach, strength
uniform vec4 swells[SWELLS]; // x, z, reach, height
uniform vec4 whirl = vec4(0.0, 0.0, 1.0, 0.0); // x, z, reach, depth of a vortex
uniform float whirl_turn = 0.0;
uniform vec4 hull = vec4(0.0, 0.0, 0.0, -1.0); // The boat's x, z and heading. Below 0 there is none
uniform float hull_speed = 0.0;
uniform mat4 ghost_from; // From the world to the whale
uniform float ghost = 0.0; // How clearly he is seen below
uniform float ghost_jaw = 0.0;
uniform float ghost_shine = 1.0; // How bright he is, for the night
uniform float ghost_clear = 14.0; // Metres of water that hide two thirds of him

varying vec3 world;
varying vec3 slope;
varying float foam_here;
varying float crest;
varying float churn;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float base = p.y;
	vec2 at = p.xz;
	float far = length(VERTEX.xz);
	vec3 n = vec3(0.0, 1.0, 0.0);
	vec3 moved = vec3(0.0);
	float fold = 0.0;
	// Around a vortex the sea turns with it.
	vec2 w = at - whirl.xy;
	float wr = length(w) / whirl.z;
	float pull = whirl.w > 0.01 ? exp(-wr * wr * 1.4) : 0.0;
	for (int i = 0; i < WAVES; i++) {
		vec4 q = waves[i];
		float reach = far * q.z * 0.028;
		float a = q.w / (1.0 + reach * reach) * (1.0 - 0.8 * pull);
		float phase = q.z * dot(q.xy, at) - speeds[i] * clock;
		float s = sin(phase), c = cos(phase);
		moved.xz += q.xy * steep * a * c;
		moved.y += a * s;
		n.xz -= q.xy * q.z * a * c;
		fold += steep * q.z * a * s;
	}
	n.y = max(1.0 - fold, 0.25);
	float foam = 0.0;
	for (int i = 0; i < FOAMS; i++) {
		vec4 q = foams[i];
		if (q.w > 0.0) {
			float d = length(at - q.xy) / q.z;
			foam += q.w * max(1.0 - d * d, 0.0);
		}
	}
	for (int i = 0; i < SWELLS; i++) {
		vec4 q = swells[i];
		if (q.w != 0.0) {
			vec2 to = at - q.xy;
			float d2 = dot(to, to) / (q.z * q.z);
			float h = q.w * exp(-d2);
			moved.y += h;
			n.xz += to * 2.0 * h / (q.z * q.z);
		}
	}
	churn = 0.0;
	if (whirl.w > 0.01) {
		float h = whirl.w * exp(-wr * wr * 5.0);
		moved.y -= h;
		n.xz -= w * 10.0 * h / (whirl.z * whirl.z);
		churn = pull;
		// Long arms of foam winding in
		float arm = sin(atan(w.y, w.x) * 3.0 + log(wr + 0.05) * 5.5 - whirl_turn);
		foam += pull * min(whirl.w * 0.4, 1.0) * (0.35 + 0.65 * smoothstep(0.1, 0.9, arm)) * smoothstep(0.02, 0.16, wr);
	}
	crest = clamp(moved.y * 0.5 + 0.5, 0.0, 1.5);
	foam_here = foam + max(fold - (1.0 - caps), 0.0) * 2.6;
	slope = n;
	p += moved;
	world = vec3(p.x, p.y - base, p.z);
	VERTEX += moved;
}

float girth(float z) {
	return mix(1.7, 2.2, smoothstep(-9.0, 0.0, z)) * smoothstep(-10.6, -8.8, z) * (1.0 - smoothstep(1.0, 11.5, z) * 0.86);
}

// How much of the whale a bent ray meets, and how far down.
vec2 whale_below(vec3 from, vec3 way) {
	vec3 o = (ghost_from * vec4(from, 1.0)).xyz;
	vec3 d = (ghost_from * vec4(way, 0.0)).xyz;
	float flat_ = dot(d.xy, d.xy);
	float t = max(-dot(o.xy, d.xy) / max(flat_, 0.02), 0.0);
	vec3 p = o + d * t;
	float z = clamp(p.z, -9.4, 12.0);
	float off = length(vec2(length(p.xy - vec2(0.0, 0.2)), max(abs(p.z - z) - 0.2, 0.0)));
	float r = girth(z);
	float seen = smoothstep(r * 1.18 + 0.15, r * 0.72, off);
	if (d.z > 0.15 && o.z < -9.0) { // Coming at the player head first
		float u = (-9.0 - o.z) / d.z;
		vec2 q = o.xy + d.xy * u;
		float in_ = smoothstep(2.0, 1.3, length(q - vec2(0.0, 0.6)));
		if (in_ > seen || u < t) {
			seen = max(seen, in_);
			t = min(t, u);
		}
	}
	if (abs(d.y) > 0.05) { // Flukes
		float u = -o.y / d.y;
		vec3 q = o + d * u;
		float x = abs(q.x);
		float in_ = smoothstep(3.5, 3.1, x) * smoothstep(10.0, 10.5, q.z - x * 0.75) * smoothstep(13.6, 13.0, q.z + x * 0.05);
		if (u > 0.0 && in_ > seen) {
			seen = in_;
			t = u;
		}
	}
	return vec2(seen, t);
}

// Seen from ahead: the pale rim of his mouth, and "two long crooked rows of white, glistening teeth".
float maw(vec3 from, vec3 way, inout float dark) {
	vec3 o = (ghost_from * vec4(from, 1.0)).xyz;
	vec3 d = (ghost_from * vec4(way, 0.0)).xyz;
	if (d.z < 0.25) {
		return 0.0;
	}
	vec3 p = o + d * ((-7.0 - o.z) / d.z);
	float reach = 5.8 * sin(ghost_jaw);
	float down = (-1.6 - p.y) / max(reach, 0.1); // 0 at the hinge, 1 at the tip
	if (down < -0.1 || down > 1.05) {
		return 0.0;
	}
	float crook = 0.55 * pow(clamp(down, 0.0, 1.0), 2.2);
	float x = p.x - crook;
	float half_ = mix(0.95, 0.26, smoothstep(0.0, 0.45, down));
	dark = max(dark, smoothstep(half_ + 0.75, half_ + 0.1, abs(x)) * smoothstep(-0.1, 0.1, down) * smoothstep(1.05, 0.9, down));
	float bone = smoothstep(half_ + 0.08, half_ - 0.02, abs(x)) * smoothstep(1.02, 0.97, down);
	float tooth = smoothstep(0.10, 0.04, abs(abs(x) - half_ * 0.82)) * smoothstep(0.55, 0.25, abs(fract(down * 21.0) - 0.5) * 2.0) * step(0.18, down);
	return max(bone * 0.42, tooth);
}

void fragment() {
	// Leave the boat's inside dry.
	float shade = 1.0;
	float wash = 0.0;
	if (hull.w >= 0.0) {
		vec2 to = world.xz - hull.xy;
		float c = cos(hull.z), s = sin(hull.z);
		vec2 q = vec2(to.x * c - to.y * s, to.x * s + to.y * c);
		float along = q.y / 3.55;
		if (abs(along) < 1.0) {
			float wide = 0.975 * pow(1.0 - pow(abs(along), 2.35), 0.72) * hull.w;
			if (abs(q.x) < wide) {
				discard;
			}
			float gap = abs(q.x) - wide;
			shade = mix(0.42, 1.0, smoothstep(0.0, 0.8, gap));
			wash = smoothstep(0.22, 0.0, gap) * (0.35 + 0.65 * smoothstep(0.5, 3.0, hull_speed));
		}
		// Her wake: a smooth lane astern between two lines, and the curl at her bow
		float back = q.y - 1.0;
		if (back > 0.0 && back < 40.0) {
			float spread = 0.55 + back * 0.17;
			wash += smoothstep(0.5, 4.0, hull_speed) * exp(-back * 0.055) * (exp(-pow((abs(q.x) - spread) / (0.18 + back * 0.03), 2.0)) + 0.5 * smoothstep(spread, 0.0, abs(q.x)));
		}
		float bow = -q.y - 2.2;
		wash += smoothstep(1.5, 6.0, hull_speed) * exp(-pow((abs(q.x) - 0.75 + bow * 0.35) / 0.32, 2.0)) * smoothstep(1.6, 0.2, abs(bow - 0.3)) * 1.2;
	}
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view = here - eye;
	float away = length(view);
	view /= away;
	vec2 p = world.xz;
	vec2 drift = waves[0].xy * clock;
	vec4 a = texture(detail, p * 0.115 + drift * 0.055);
	vec4 b = texture(detail, p.yx * 0.37 - drift * 0.11 + 0.4);
	vec4 far_ = texture(detail, p * 0.021 + drift * 0.018 + 0.7);
	float near = 1.0 / (1.0 + away * away * 0.0012);
	vec2 tilt = (far_.ba - 0.5) * 0.30 + (a.ba - 0.5) * (0.22 + 0.40 * near) + (b.ab - 0.5) * 0.40 * near;
	vec3 n = normalize(vec3(slope.x + tilt.x * ripple, slope.y, slope.z + tilt.y * ripple));
	if (!FRONT_FACING) {
		n.y = abs(n.y);
	}
	float face = max(dot(-view, n), 0.0);
	float mirror = 0.02 + 0.98 * pow(1.0 - face, 5.0);
	mirror = mix(mirror, min(mirror, 0.62), smoothstep(20.0, 300.0, away)); // Rough water far off never mirrors fully
	vec3 bounce = reflect(view, n);
	bounce.y = abs(bounce.y) + 0.02;
	vec3 sky = sky_at(normalize(bounce));
	// Light that went through a crest comes out green on the side away from the sun.
	float through = pow(max(dot(view, vec3(sun_way.x, 0.0, sun_way.z)), 0.0), 2.0) * 0.6 + 0.25;
	vec3 body = mix(deep, thin, clamp((crest - 0.42) * 0.8, 0.0, 1.0) * through + 0.16 * max(dot(n, sun_way), 0.0));
	body += thin * churn * 0.25;
	if (ghost > 0.0) {
		vec3 smooth_ = normalize(vec3(slope.x + tilt.x * 0.3, slope.y * 1.5, slope.z + tilt.y * 0.3));
		vec3 bent = refract(view, smooth_, 0.75);
		vec2 w = whale_below(vec3(world.x, world.y, world.z), bent);
		float dark = 0.0;
		float teeth = ghost_jaw > 0.05 ? maw(vec3(world.x, world.y, world.z), bent, dark) : 0.0;
		float clear = exp(-w.y / ghost_clear) * ghost;
		vec3 white = mix(thin * 1.25, vec3(0.80, 0.87, 0.84), clear * clear) * (0.8 + 0.25 * a.g) * ghost_shine;
		body = mix(body, white, w.x * clear);
		body = mix(body, deep * 0.5, dark * clear * 0.9);
		body = mix(body, vec3(0.86, 0.90, 0.84), teeth * clear);
	}
	vec3 c = mix(body * shade, sky, mirror * mix(0.6, 1.0, shade));
	// The sun's road
	vec3 half_way = normalize(sun_way - view);
	float hot = max(dot(n, half_way), 0.0);
	c += sun_color * sun_glow * (pow(hot, 500.0) * 3.2 + pow(hot, 70.0) * 0.07) * shade;
	// Foam
	float f = min(foam_here + wash, 0.88 + 0.2 * wash);
	float lace = a.r * 0.62 + b.r * 0.38;
	float white_ = smoothstep(1.0 - f * 0.92, 1.28 - f * 0.55, lace + 0.28) * step(0.02, f);
	vec3 lit = foam_color * (0.62 + 0.42 * max(dot(n, sun_way), 0.0)) * mix(0.8, 1.0, shade);
	c = mix(c, lit, clamp(white_, 0.0, 0.94));
	// Out of sight at the edge
	float lost = 1.0 - exp(-pow(away / haze, 1.6));
	c = mix(c, sky_at(normalize(vec3(view.x, 0.015, view.z))), clamp(lost, 0.0, 1.0));
	ALBEDO = c;
}
