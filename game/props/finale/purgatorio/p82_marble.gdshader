shader_type spatial;
// Made by tools/finale/p82_shaders.py from purgatorio_marble.gdshader. Don't edit it.
// The marble of the mountain of Purgatorio: finale_rock.gdshader with beds that slope a little, a different
// warmth in each, dark thin joints between them and gray weather streaks down the cliffs. The second
// texture (grass, sand) shows where the paint is 0, and gathers along the joints and on flat places.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"
#include "res://game/props/finale/purgatorio/purgatorio_low.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Where the paint is 0.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0; // Lifts a dark texture.
uniform float meters = 3.0; // How wide the texture is.
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float second_depth = 1.0; // Of that, where the second texture shows.
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float second_roughness : hint_range(0.0, 1.0) = 0.9;
uniform vec2 seen = vec2(0.0); // Of the key lights, at least. For loose stones, which have no shadows painted in.
uniform float bed = 1.7; // How thick the beds are. 0 has none, for floors and carved work.
uniform float joints = 1.0;
uniform float weather = 1.0;
uniform float growth = 0.5; // How much of the second texture creeps in beyond the paint.
uniform vec3 warm : source_color = vec3(0.97, 0.90, 0.81);
uniform vec3 cold : source_color = vec3(0.77, 0.79, 0.84);
uniform float shine = 0.0; // Wet or polished: the keys glint on it.

uniform float slabs = 0.0; // Flagstones on level ground.

varying vec3 place;
varying vec3 facing;


uniform vec4 standing[24]; // What stands on the ground: x, z, how high and how wide. Less than 0 is a plain post.
uniform int standing_count = 0;
uniform vec4 trees[8]; // The cypresses, in the same way.
uniform int trees_count = 0;

// The shadow of a figure or a post on level ground, and in `foot` the dark close round it.
float shade_of(vec2 r, float low, float high, float wide, vec2 way, float long_, inout float foot) {
	float h = dot(r, way) / long_ + low;
	float d = abs(r.x * way.y - r.y * way.x);
	float w = abs(wide);
	float soft = 0.012 + 0.030 * max(h, 0.0);
	float off = length(r);
	if (off > w * 2.0 && (h < -0.1 || h > high + soft || d > max(w, high * 0.058) + soft)) { // Most are too far away to matter.
		return 1.0;
	}
	foot *= 1.0 - 0.45 * smoothstep(w * 2.0, w * 0.6, off);
	float t = clamp(h / high, 0.0, 1.0);
	float body = w;
	if (wide > 0.0) {
		float head = (h - high * 0.925) / (high * 0.075);
		body = max(w * mix(1.0, 0.62, t) * step(t, 0.84) * smoothstep(0.845, 0.79, t), high * 0.058 * sqrt(max(1.0 - head * head, 0.0)));
	}
	return 1.0 - smoothstep(soft, -soft, d - body) * smoothstep(-0.1, 0.05, h) * smoothstep(soft, -soft, h - high);
}

float p82_shade(vec3 p, inout float foot) {
	vec2 run = -smoke_sun.xz / smoke_sun.y;
	float long_ = length(run);
	vec2 way = run / long_;
	float seen_ = 1.0;
	// The row, whose places are worked out as in P82People.
	float first = floor((p.z - 0.55 + 5.6) / 0.64);
	for (int i = 0; i < 5; i++) {
		float n = first + float(i);
		float z = -5.6 + n * 0.64;
		if (n >= 0.0 && z < 13.7) {
			seen_ = min(seen_, shade_of(p.xz - vec2(-0.7 + 0.95 * sin(z * 0.27 + 0.4), z), p.y, 1.72, 0.33, way, long_, foot));
		}
	}
	vec2 arm = p.xz - run * 1.40;
	if (arm.y > -5.6 && arm.y < 13.4) {
		seen_ = min(seen_, smoothstep(0.02, 0.10, abs(arm.x + 0.12 + 0.7 - 0.95 * sin(arm.y * 0.27 + 0.4))));
	}
	for (int i = 0; i < standing_count; i++) {
		seen_ = min(seen_, shade_of(p.xz - standing[i].xy, p.y, standing[i].z, standing[i].w, way, long_, foot));
	}
	// The beam over the bell.
	vec2 beam = abs(p.xz - run * 2.5 - vec2(3.75, 8.4)) - vec2(0.05, 0.92);
	seen_ = min(seen_, smoothstep(-0.10, 0.10, max(beam.x, beam.y) - 0.12));
	for (int i = 0; i < trees_count; i++) {
		vec2 r = p.xz - trees[i].xy;
		float h = dot(r, way) / long_;
		float t = clamp(h / trees[i].z, 0.0, 1.0);
		float d = abs(r.x * way.y - r.y * way.x);
		if (length(r) > 1.2 && (h < 0.0 || h > trees[i].z || d > trees[i].w * 1.46 + 0.03 + 0.030 * h)) {
			continue;
		}
		float leaf = 0.16 * sin(h * 7.0 + trees[i].x * 9.0) + 0.10 * sin(h * 17.0 + d * 9.0);
		float body = trees[i].w * (0.25 + 0.9 * pow(max(sin(pow(abs(t), 0.62) * 3.14159), 0.0), 0.7)) * (1.0 + leaf);
		float soft = 0.03 + 0.030 * max(h, 0.0);
		seen_ = min(seen_, 1.0 - 0.93 * smoothstep(soft, -soft, d - body) * smoothstep(0.0, 0.2, h) * smoothstep(0.0, -0.3, h - trees[i].z));
		foot *= 1.0 - 0.4 * smoothstep(1.2, 0.2, length(r));
	}
	return seen_;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec4 smoke = vec4(0.0, 0.0, 0.0, 1.0);
	if (smoke_thick > 0.001) {
		smoke = smoke_between(CAMERA_POSITION_WORLD, place, smoke_grain(FRAGCOORD.xy));
	}
	if (finale_detail < 0.25 && smoke.a + fwidth(smoke.a) < 0.006) {
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = smoke.rgb;
	} else {
		vec3 n = normalize(facing);
		vec3 w = pow(abs(n), vec3(5.0));
		w = sides_that_count(w);
		vec3 p = place / meters;
		// A wider, turned copy hides that the texture repeats.
		vec3 near = three(rock_color, p, w);
		bool low = purgatorio_is_low();
		vec3 far = low ? askew(rock_color, p * 0.23 + 0.37) : three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
		vec3 color = near * mix(vec3(0.75), vec3(1.35), dot(far, vec3(0.333))) * tint.rgb * bright;
		float wide = dot(far, vec3(0.333));
		float joint = 0.0;
		float wall = 1.0 - smoothstep(0.45, 0.8, abs(n.y));
		if (bed > 0.0) {
			float layer = (place.y + place.x * 0.05 - place.z * 0.03 + (wide - 0.5) * 0.9 + (near.g - 0.6) * 0.12) / bed;
			float which = floor(layer);
			float into = layer - which;
			float kind = fract(sin(which * 12.9898) * 43758.55);
			float half_ = abs(fract(layer * 3.0 + kind) - 0.5) * 2.0; // Fainter beds inside each.
			joint = smoothstep(0.055, 0.0, min(into, 1.0 - into)) * joints * wall;
			color *= mix(vec3(1.0), mix(cold, warm, kind) * 1.28, 0.55);
			color *= 1.0 - 0.12 * smoothstep(0.86, 1.0, half_) * wall * joints;
			color *= 1.0 - 0.6 * joint;
		}
		vec2 run = w.x > w.z ? place.zy : place.xy;
		float runs = wall * weather;
		if (!low || runs + fwidth(runs) > 0.0) {
			float streak = texture(rock_color, run * vec2(0.083, 0.011) + 0.4).g;
			streak *= low ? 0.66 : texture(rock_color, run * vec2(0.31, 0.035)).g;
			color *= mix(vec3(1.0), vec3(0.60, 0.61, 0.66), smoothstep(0.52, 0.30, streak) * runs * 0.8);
		}
		float creep = growth * (joint * 0.45 + smoothstep(0.55, 0.9, n.y) * 0.35 * (1.0 - COLOR.r * 0.6) + (0.5 - wide) * 0.5);
		float second = 1.0 - smoothstep(0.35, 0.65, COLOR.a + (dot(near, vec3(0.333)) - 0.4) * 0.5 - creep);
		vec3 bent = n;
		float away = distance(CAMERA_POSITION_WORLD, place);
		if (!low || away < 45.0) { // Farther off, a texture this fine only shimmers.
			bent += depth * mix(1.0, second_depth, second) * three_bump(rock_normal, p, w) * (low ? smoothstep(45.0, 30.0, away) : 1.0);
		}
		bent = normalize(bent);
		if (!low || second + fwidth(second) > 0.0) {
			color = mix(color, three(second_color, place / second_meters, w) * second_tint.rgb, second);
		float laid = smoothstep(0.30, 0.52, wide + 0.10) * smoothstep(0.80, 0.93, n.y) * slabs; // At most. On Low nothing is worked out where none show.
		if (slabs > 0.0 && (finale_detail >= 0.25 || laid + fwidth(laid) > 0.0)) {
			// Old flagstones, laid in rows, with grass in the joints and bare rock where they are worn away.
			vec2 g = place.xz - smoke_base.xz + 0.05 * vec2(sin(place.z * 1.7), sin(place.x * 2.1));
			float row = floor(g.x / 1.25);
			float shift = fract(sin(row * 41.7) * 913.3);
			float long_ = mix(1.35, 2.2, fract(shift * 7.7));
			float number = floor(g.y / long_ + shift);
			vec2 in_ = vec2(g.x / 1.25 - row, g.y / long_ + shift - number);
			vec2 off = min(in_, 1.0 - in_) * vec2(1.25, long_);
			float own = fract(sin(row * 12.9 + number * 78.2) * 43758.5);
			float worn_ = smoothstep(0.30, 0.52, wide + 0.10 * own) * smoothstep(0.80, 0.93, n.y) * slabs;
			float gap = smoothstep(0.075, 0.018, min(off.x, off.y) + (near.g - 0.6) * 0.09) * worn_;
			float brink = smoothstep(0.16, 0.05, min(off.x, off.y)) * worn_;
			color = mix(color, vec3(dot(color, vec3(0.34, 0.45, 0.21))) * vec3(1.02, 1.0, 0.965), 0.55 * worn_ * (1.0 - second));
			vec3 kind_ = own > 0.80 ? vec3(0.50, 0.55, 0.60) : own > 0.66 ? vec3(0.92, 0.76, 0.68) : mix(vec3(0.86, 0.86, 0.87), vec3(1.16, 1.13, 1.07), own / 0.66);
			color *= mix(vec3(1.0), kind_, worn_ * (1.0 - second));
			color *= 1.0 - 0.16 * brink * (1.0 - second);
			float grown = gap * (1.0 - second);
			if (finale_detail >= 0.25 || grown + fwidth(grown) > 0.0) {
				vec3 moss = three(second_color, place / second_meters, w) * second_tint.rgb * 0.55;
				color = mix(color, mix(color * 0.42, moss, smoothstep(0.35, 0.65, fract(own * 5.3 + wide))), grown);
			}
			bent = normalize(bent - vec3((in_.x > 0.5 ? -1.0 : 1.0) * step(off.x, off.y), 0.0, (in_.y > 0.5 ? -1.0 : 1.0) * step(off.y, off.x)) * brink * 0.18);
		}
		}
		vec2 reaches = max(COLOR.gb, seen);
		float near_foot = 1.0;
		if (slabs > 0.0 && COLOR.g > 0.01) {
			reaches.x *= p82_shade(place - smoke_base, near_foot);
		}
		vec3 light = finale_light(place, bent, COLOR.r * near_foot, reaches, 0.12);
		vec3 view = normalize(CAMERA_POSITION_WORLD - place);
		vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - place);
		float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 40.0) * shine * reaches.x * exp(-distance(CAMERA_POSITION_WORLD, place) * 0.09);
		ALBEDO = color;
		NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
		ROUGHNESS = mix(roughness, second_roughness, second);
		SPECULAR = 0.3;
		AO = COLOR.r;
		AO_LIGHT_AFFECT = 0.5;
		EMISSION = color * light + finale_key_a_color.rgb * glint;
		EMISSION *= smoke_shade(place);
		if (smoke_thick > 0.001) {
			EMISSION += color * smoke_lit(place, bent, CAMERA_POSITION_WORLD) * COLOR.r;
			ALBEDO *= smoke.a;
			SPECULAR *= smoke.a;
			EMISSION = EMISSION * smoke.a + smoke.rgb;
		}
	}
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, place), smoke.a);
}
