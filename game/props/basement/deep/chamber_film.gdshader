shader_type spatial;
// The thin water on the chamber's floor. It mirrors the stone, the lamps and what stands
// outside the windows. Like water.gdshader it works out where each reflected ray lands.
render_mode unshaded, shadows_disabled;

#include "view.gdshaderinc"

uniform sampler2D view_middle : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D view_near : source_color, filter_linear_mipmap, repeat_disable;
uniform float shown = 0.0;
uniform float bright = 1.0;
uniform vec3 mist : source_color = vec3(0.6);
uniform float mist_by = 0.0;
uniform vec3 light = vec3(0.0); // What the windows shed on the walls.
uniform vec3 middle; // Of the chamber's floor, in the world.
uniform sampler2D stones : source_color, repeat_enable, filter_linear_mipmap;
uniform float stone_scale = 0.33;
uniform vec3 stone_tint = vec3(1.0, 0.98, 0.92);
uniform vec4 lamps[2]; // Place and strength.
uniform vec3 flame = vec3(1.0, 0.62, 0.3);
uniform vec4 ripples[16]; // Where, when and how strong.
uniform float now = 0.0;
uniform sampler2D depths : hint_depth_texture, filter_nearest;

const vec3 HALF_ROOM = vec3(19.6, 4.6, 14.6);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slopes(vec2 at, float far) {
	vec2 s = vec2(0.8, 0.6) * cos(dot(at, vec2(0.8, 0.6)) * 2.3 + now * 0.8) * 0.010;
	s += vec2(-0.5, 0.87) * cos(dot(at, vec2(-0.5, 0.87)) * 4.1 - now * 1.1) * 0.010;
	s += vec2(0.97, -0.24) * cos(dot(at, vec2(0.97, -0.24)) * 7.3 + now * 1.7) * 0.008 / (1.0 + far * 0.04);
	return s * 0.24;
}

vec3 lit(vec3 at, vec3 facing) {
	vec3 sum = vec3(0.02, 0.022, 0.024) + light * (0.35 + 0.65 * smoothstep(4.0, 18.0, max(abs(at.x), at.z + 4.0)));
	for (int i = 0; i < 2; i++) {
		vec3 to = middle + lamps[i].xyz - at;
		float d = length(to);
		sum += flame * lamps[i].w * (0.3 + 0.7 * max(dot(facing, to / max(d, 0.01)), 0.0)) * 2.4 / (1.0 + 0.55 * d * d);
	}
	return sum;
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 way = world - eye;
	float far = max(length(way), 0.001);
	way /= far;
	vec2 slope = slopes(world.xz, far);
	for (int i = 0; i < 16; i++) {
		float age = now - ripples[i].z;
		if (ripples[i].w > 0.0 && age < 5.0) {
			vec2 off = world.xz - ripples[i].xy;
			float d = length(off) + 0.001;
			float behind = d - age * 0.85 - 0.05;
			slope += off / d * cos(behind * 16.0) * exp(-behind * behind * 9.0) * ripples[i].w * exp(-age * 0.9) * 0.16;
		}
	}
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 ray = reflect(way, up);
	ray.y = abs(ray.y) + 0.002;
	vec3 from = world - middle;
	vec3 safe = mix(ray, vec3(0.00001), lessThan(abs(ray), vec3(0.00001)));
	// The walls and the ceiling, then the block in the middle, then the table before it.
	vec3 reach = (mix(vec3(-HALF_ROOM.x, 0.0, -HALF_ROOM.z), HALF_ROOM, step(0.0, safe)) - from) / safe;
	float t = min(reach.x, min(reach.y, reach.z));
	vec3 facing = t == reach.x ? vec3(-sign(safe.x), 0.0, 0.0) : (t == reach.y ? vec3(0.0, -1.0, 0.0) : vec3(0.0, 0.0, -sign(safe.z)));
	vec3 a = (vec3(-8.0, -1.0, -5.5) - from) / safe;
	vec3 b = (vec3(8.0, HALF_ROOM.y, 1.3) - from) / safe;
	vec3 first = min(a, b);
	vec3 last = max(a, b);
	float enter = max(first.x, first.z);
	if (enter > 0.0 && enter < min(last.x, last.z) && enter < t) {
		t = enter;
		facing = first.x > first.z ? vec3(-sign(safe.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(safe.z));
	}
	vec3 at = from + ray * t;
	float glass = 0.0;
	if (t == reach.x) {
		float z = at.z + 1.15;
		glass = 1.0 - smoothstep(1.76, 1.82, abs(z - 4.1 * clamp(round(z / 4.1), 0.0, 3.0)));
	} else if (t == reach.z && at.z > 0.0) {
		float x = abs(at.x) - 7.65;
		glass = 1.0 - smoothstep(1.76, 1.82, abs(x - 4.1 * clamp(round(x / 4.1), 0.0, 2.0)));
	}
	glass *= smoothstep(0.16, 0.24, at.y) * (1.0 - smoothstep(3.66, 3.74, at.y));
	vec2 on = abs(facing.y) > 0.5 ? at.xz : (abs(facing.x) > 0.5 ? at.zy : at.xy);
	vec3 seen = textureLod(stones, (on + middle.xz) * stone_scale, 1.5 + far * 0.06).rgb * stone_tint * lit(at + middle, facing);
	if (glass > 0.0) {
		vec3 out_there = vec3(0.007, 0.016, 0.016);
		if (shown > 0.001) {
			vec3 year = textureLod(view_far, view_uv(view_point(world, ray, 1300.0, view_ground.z)), 1.5).rgb;
			vec4 layer = textureLod(view_middle, view_uv(view_point(world, ray, 170.0, view_ground.y)), 1.5);
			year = mix(year, layer.rgb, layer.a);
			layer = textureLod(view_near, view_uv(view_point(world, ray, 46.0, view_ground.x)), 1.5);
			year = mix(year, layer.rgb, layer.a);
			out_there = mix(out_there, mix(year, mist, mist_by) * bright, shown);
		}
		seen = mix(seen, out_there, glass);
	}
	for (int i = 0; i < 2; i++) {
		vec3 to = middle + lamps[i].xyz - world;
		float s = dot(to, ray);
		if (s > 0.0 && s < t + 0.6) {
			vec3 miss = to - ray * s;
			float d = dot(miss, miss);
			seen += flame * lamps[i].w * (5.0 * exp(-d * 260.0) + 0.35 * exp(-d * 12.0));
		}
	}
	float mirror = 0.09 + 0.91 * pow(1.0 - clamp(-dot(way, up), 0.0, 1.0), 2.9);
	vec4 behind_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	float thick = max(length(behind_view.xyz / behind_view.w) - length(VERTEX), 0.0);
	float veil = 1.0 - exp(-thick * 0.6);
	vec3 body = vec3(0.006, 0.010, 0.009) * (0.4 + lit(world, vec3(0.0, 1.0, 0.0)) * 1.4);
	float solid = 1.0 - (1.0 - veil) * (1.0 - mirror);
	ALBEDO = (body * veil * (1.0 - mirror) + seen * mirror) / max(solid, 0.001);
	ALPHA = solid * smoothstep(0.0, 0.03, thick);
}
