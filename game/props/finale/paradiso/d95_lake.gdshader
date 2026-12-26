shader_type spatial;
// The floor: first a black water that only shows itself in rings, then the lake of light, in which the
// rose mirrors itself as a hill does in the water at its base. What stands in the picture anyway is taken
// from there, and the rest is worked out: the point, the nine rings with their seraphs, and the petals.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_opaque;
#include "d95.gdshaderinc"

uniform sampler2D drawn : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float day = 0.0;
uniform float swell = 0.0; // A ring that runs out from the point after the touch, in meters.
uniform float crown = 0.0; // How much of the rings' light lies on it.
uniform mat4 crown_place; // From the level into the plane of the rings.
uniform vec3 point_at = vec3(0.0, 1.45, 50.0);
uniform float spin[9];
uniform vec4 rings[9]; // Their radius, the size of their seraphs, how many rows and how many in one.

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
}

float wave(vec2 p) {
	// Each turned against the others, or their grid shows.
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	vec2 r = mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28)) * p;
	return cloud(p * 0.23 + TIME * vec2(0.04, 0.06)) + 0.36 * cloud(q * 0.7 - TIME * vec2(0.08, 0.05)) + 0.09 * cloud(r * 2.4 + TIME * vec2(0.2, -0.14));
}

vec3 ember(float ring) {
	float t = ring / 8.0;
	return t < 0.5 ? mix(vec3(1.2, 0.75, 0.3), vec3(1.1, 0.52, 0.12), t * 2.0) : mix(vec3(1.1, 0.52, 0.12), vec3(0.85, 0.16, 0.06), t * 2.0 - 1.0);
}

// The rings as they are met on the way from `from` along `way`. Alpha is how much they cover.
vec4 fires(vec3 from, vec3 way) {
	vec3 p = (crown_place * vec4(from, 1.0)).xyz;
	vec3 d = mat3(crown_place) * way;
	float t = -p.z / (abs(d.z) < 0.0001 ? 0.0001 : d.z);
	if (t < 0.0) {
		return vec4(0.0);
	}
	vec2 q = p.xy + d.xy * t;
	float r = length(q);
	float a = atan(q.y, q.x);
	vec4 found = vec4(0.0);
	for (int i = 0; i < 9; i++) {
		vec4 it = rings[i];
		float line = smoothstep(0.10 * it.y, 0.0, abs(r - it.x + it.y * 0.36));
		float band = smoothstep(it.x - it.y * 0.42, it.x - it.y * 0.2, r) * smoothstep(it.x + it.y * (0.62 * (it.z - 1.0) + 0.75), it.x + it.y * (0.62 * (it.z - 1.0) + 0.3), r);
		if (band + line > 0.0) {
			float high = (r - it.x + it.y * 0.4) / (it.y * 0.62);
			float x = fract((a - spin[i]) / TAU_ * it.w + 0.5 + 0.5 * floor(high)); // Each row stands between those of the last.
			float y = fract(high);
			float body = smoothstep(1.1, 0.0, length(vec2((x - 0.5) * 2.4, (y - 0.5) * 2.0)));
			found = vec4(ember(float(i)) * (band * (0.42 + 0.40 * body) + line * 0.9), clamp(band * 0.8 + line, 0.0, 1.0));
		}
	}
	return found;
}

// What the water sees of the rose from `from` along `way`.
vec3 rose(vec3 from, vec3 way, vec2 shift, mat4 to_clip, mat4 from_clip) {
	vec2 flat_ = way.xz / max(length(way.xz), 0.0001);
	vec2 p = from.xz - MIDDLE.xz;
	float steep = way.y / max(length(way.xz), 0.0001);
	float w = 0.0;
	float run = 0.0;
	float along = dot(p, flat_);
	for (int i = 0; i < 5; i++) {
		float wide = lip_out_at(w) - 2.0;
		run = -along + sqrt(max(along * along - dot(p, p) + wide * wide, 0.0));
		w = clamp(mix(w, turns_at(from.y + run * steep), 0.75), -1.0, TURNS + 1.0);
	}
	vec3 hit = from + vec3(flat_.x, steep, flat_.y) * run;
	float a = atan(hit.x - MIDDLE.x, -(hit.z - MIDDLE.z)) / TAU_;
	float m = w - a;
	float next = ceil(m) + a; // The petal whose lip is above this place.
	float h = clamp(1.0 - (next - w) * 0.56, 0.0, 1.0);
	float u = (fract(next * ROUND + 0.5) - 0.5) * 1.28;
	u *= 1.0 - smoothstep(0.40, 0.64, abs(u)); // Or one petal would end against the next in a hard line.
	vec3 color = petal_color(clamp(next, -0.5, TURNS), u, h, 0.75, smoothstep(0.93, 1.0, h), beams(hit), run);
	color = mix(LAPIS, color, petal_light(clamp(next, -0.5, TURNS)));
	color = mix(color, BEYOND, smoothstep(TURNS - 0.4, TURNS + 0.1, w) * glory);
	color = mix(LAPIS * 0.6, color, smoothstep(0.45, 1.0, opened)); // Before that there is little to see.
	// Rather the picture itself, where it holds the same place.
	vec4 clip = to_clip * vec4(hit + vec3(0.0, ground, 0.0), 1.0);
	if (clip.w > 0.0) {
		vec2 uv = clip.xy / clip.w * 0.5 + 0.5 + shift;
		vec4 back = from_clip * vec4(uv * 2.0 - 1.0, texture(depth, uv).r, 1.0);
		float is_far = -back.z / back.w;
		vec2 inside = smoothstep(vec2(0.0), vec2(0.07), uv) * smoothstep(vec2(1.0), vec2(0.93), uv);
		float good = inside.x * inside.y * smoothstep(0.24, 0.30, is_far / clip.w); // Seraphs and angels before it count too, or they would cut holes.
		color = mix(color, textureLod(drawn, uv, 1.0).rgb, good);
	}
	return color;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	float r = distance(at.xz, MIDDLE.xz);
	float far = distance(at, eye);
	float e = 0.15 + far * 0.015;
	float h = wave(at.xz);
	vec2 slope = vec2(wave(at.xz + vec2(e, 0.0)) - h, wave(at.xz + vec2(0.0, e)) - h) / e;
	slope *= mix(0.055, 0.012, smoothstep(24.0, 42.0, r)) * mix(1.0, 0.35, smoothstep(10.0, 60.0, far)); // Calm at the shore.
	float ripple = exp(-pow(abs((r - swell) * 0.35), 2.0)) * step(0.01, swell);
	vec2 out_ = (at.xz - MIDDLE.xz) / max(r, 0.01);
	slope += out_ * sin((r - swell) * 3.0) * ripple * 0.04;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 way = normalize(at - eye);
	vec3 back = reflect(way, n);
	back.y = max(back.y, 0.004);
	float glance = pow(1.0 - clamp(dot(-way, n), 0.0, 1.0), 3.0);
	vec4 burning = fires(at, back) * crown;
	float near = max(dot(back, normalize(point_at - at)), 0.0);
	vec3 star = vec3(1.0, 0.9, 0.7) * (pow(abs(near), 900.0) * 7.0 + pow(abs(near), 90.0) * 0.9 + pow(abs(near), 14.0) * 0.12) * crown;
	vec3 color = LAPIS * 0.25 * glance;
	float cover = clamp(0.16 + glance * 0.5, 0.0, 0.85);
	if (day > 0.0) {
		vec3 mirrored = rose(at, back, vec2(slope.x, -slope.y) * 0.25, PROJECTION_MATRIX * VIEW_MATRIX, INV_PROJECTION_MATRIX);
		mirrored = mix(mirrored, burning.rgb * 1.1, burning.a) + star;
		// Under the mirror it is deep and blue, with slow veils of light in it.
		float veil = cloud(at.xz * 0.09 + TIME * 0.02) * 0.65 + cloud(at.xz * 0.27 - TIME * 0.03) * 0.35;
		vec3 deep = mix(vec3(0.012, 0.035, 0.17), vec3(0.07, 0.15, 0.42), smoothstep(0.25, 0.8, veil)) + vec3(0.55, 0.38, 0.18) * exp(-r * r * 0.006);
		vec3 bright = mix(deep, mirrored, 0.34 + 0.6 * glance);
		color = mix(color, bright, day);
		cover = mix(cover, 1.0, day);
	}
	// In the dark only the slopes shine, toward the point.
	float night = 1.0 - day;
	color += (star * 0.8 + burning.rgb * 0.22 + vec3(1.0, 0.86, 0.62) * ripple * 0.35) * night;
	cover = max(cover, clamp(pow(abs(near), 90.0) + ripple * 0.4 * night, 0.0, 0.9));
	ALBEDO = color;
	ALPHA = pane.x > 0.0 ? 1.0 : cover;
}
