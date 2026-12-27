shader_type spatial;
// The runners in the wall: marble that moves. All of a stride is in two pictures, see tools/finale/p83_runners.py.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "p83_light.gdshaderinc"
#include "p83_runner.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.92, 0.89, 0.84);
uniform vec3 inner : source_color = vec3(1.0, 0.93, 0.80); // The light in them.
uniform float roughness : hint_range(0.0, 1.0) = 0.5;

varying vec3 at;
varying vec3 facing;
varying vec3 own;
varying vec3 own_way; // Which way a place faces before it moves.
varying float open;
varying flat float inside;
varying flat float tone;
varying vec2 cloth; // Along and down a piece of cloth, 0 on the body.

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float b = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	int one;
	int two;
	float share;
	p83_frames(INSTANCE_CUSTOM.x, one, two, share);
	int id = int(UV.x + 0.5);
	vec3 here = mix(p83_place(id, one), p83_place(id, two), share);
	vec4 turned = mix(p83_normal(id, one), p83_normal(id, two), share);
	own = p83_place(id, 0); // Veins stay with the body.
	own_way = p83_normal(id, 0).xyz;
	here.x *= INSTANCE_CUSTOM.y;
	turned.x /= max(INSTANCE_CUSTOM.y, 0.05);
	VERTEX = here;
	NORMAL = normalize(turned.xyz);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	open = turned.a;
	inside = INSTANCE_CUSTOM.z;
	tone = INSTANCE_CUSTOM.w;
	cloth = UV2;
}

void fragment() {
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	if (cloth.y > 0.0) { // Fine pleats that run from where the cloth hangs to its hem.
		// Their slope is worked out, not taken from the step to the next pixel: along a sharp hollow that is another
		// one in every second pixel, and shows as the teeth of a saw.
		vec3 dx = dFdx(at);
		vec3 dy = dFdy(at);
		vec2 along = vec2(dFdx(cloth.x), dFdy(cloth.x));
		vec2 down = vec2(dFdx(cloth.y), dFdy(cloth.y));
		float bend = cloth.y * 5.0 + cloth.x * 1.3;
		float u = cloth.x + 0.35 * sin(bend);
		vec2 grows = along + 0.35 * cos(bend) * (1.3 * along + 5.0 * down);
		float wide = abs(grows.x) + abs(grows.y);
		float hollow_ = sin(u * PI);
		float steep = -0.8 * PI * hollow_ * cos(u * PI) * pow(hollow_ * hollow_ + 0.03 + 4.0 * wide * wide, -0.6) + 0.474 * TAU * cos(u * 2.37 * TAU + 1.9);
		steep *= 0.024 * smoothstep(0.0, 0.25, cloth.y) * (1.0 - smoothstep(0.18, 0.5, (abs(along.x) + abs(along.y)) * 2.4));
		vec3 r1 = cross(dy, normal);
		vec3 r2 = cross(normal, dx);
		float det = dot(dx, r1);
		vec3 slope = sign(det) * steep * (grows.x * r1 + grows.y * r2) / max(abs(det), 1e-10);
		normal = normalize(normal - slope / sqrt(1.0 + dot(slope, slope) / 0.45)); // Near the neck they are narrow, but no steeper.
	}
	bool low_ = finale_detail < 0.25; // On Low, what is too fine to be seen from here is left out.
	float dist = distance(CAMERA_POSITION_WORLD, at);
	float small = 0.5;
	float vein = 0.0;
	if (!low_ || dist < 9.0) {
		small = cloud(own * 23.0);
		small = low_ ? mix(small, 0.5, smoothstep(5.0, 9.0, dist)) : small;
	}
	float soft = cloud(own * 6.0 + tone * 20.0) * 0.6 + small * 0.4;
	if (!low_ || dist < 9.0) {
		vein = smoothstep(0.10, 0.0, abs(cloud(own * 1.7 + soft * 0.5 + tone * 9.0) - 0.5)) * 0.07;
		vein *= low_ ? smoothstep(9.0, 5.0, dist) : 1.0;
	}
	vec3 stone = color * mix(0.86, 1.06, soft) * mix(vec3(0.97, 0.98, 1.02), vec3(1.03, 1.0, 0.95), tone) * (1.0 - vein);
	// Chisel marks, pores and dirt stay with the body too. How they bend its surface is turned the way it has moved.
	vec3 before = normalize(FRONT_FACING ? own_way : -own_way);
	vec3 cut = before;
	float gloss;
	float metal = 0.0;
	stone = figure_carving(stone, 0.0, mix(0.55, 1.0, open), 0.0, own, vec3(0.0, 1.0, 0.0), dist, tone, cut, gloss, metal);
	vec3 axis = cross(before, normal);
	float level = dot(before, normal);
	if (level > -0.95) {
		normal = normalize(cut * level + cross(axis, cut) + axis * dot(axis, cut) / (1.0 + level));
	}
	float hollow = mix(0.70, 1.0, open);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 out_ = normalize(at.xz + vec2(1e-12)); // The mountain hides what is behind it.
	// Polished white stone in full sun would be brighter than can be shown, and lose its folds.
	vec2 seen = vec2(0.52 * p83_bars(at) * smoothstep(-0.3, 0.1, dot(out_, finale_key_a.xz)), smoothstep(-0.3, 0.1, dot(out_, finale_key_b.xz)));
	vec3 light = finale_light(at, normal, mix(0.4, 1.0, open), seen, 0.18) + p83_bounce(at, normal) * mix(0.5, 1.0, open);
	light *= mix(0.55, 1.12, dot(normal, normalize(vec3(out_.x, 0.9, out_.y))) * 0.5 + 0.5); // The mountain is dark behind them.
	// Thin marble lets a low light through from behind.
	float through = pow(max(dot(-view, finale_key_a.xyz), 0.0), 3.0) * seen.x * 0.35 + 0.0;
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 2.5);
	float spot = pow(max(dot(normal, normalize(view + finale_key_a.xyz)), 0.0), 40.0) * seen.x;
	float moon = pow(max(dot(normal, normalize(view + finale_key_b.xyz)), 0.0), 30.0);
	ALBEDO = stone * hollow * 0.75;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = roughness;
	SPECULAR = 0.4;
	AO = open;
	EMISSION = stone * hollow * (light + finale_key_a_color.rgb * through * edge)
			+ (finale_key_a_color.rgb * spot * 0.22 + finale_key_b_color.rgb * moon * 0.25) * open
			+ inner * inside * (0.02 + 0.80 * edge + 0.20 * soft * soft) * mix(0.25, 1.0, open);
}
