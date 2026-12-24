shader_type spatial;
// Black water that mirrors its surroundings without a second camera. The space
// around it is a box, perhaps with columns, so each pixel works out where its
// reflected ray lands, what is there and how the lamps light it.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 box_min;
uniform vec3 box_max;
uniform sampler2D stones : source_color, repeat_enable, filter_linear_mipmap;
uniform float stone_scale = 0.5;
uniform vec3 stone_tint = vec3(0.56, 0.63, 0.7);
uniform vec4 columns = vec4(0.0); // First column, then the steps to the next.
uniform float column_radius = 0.0;
uniform vec4 lamps[16]; // Place and strength.
uniform int lamp_count = 0;
uniform vec3 flame = vec3(1.0, 0.62, 0.3);
uniform vec4 ripples[16]; // Where, when and how strong.
uniform float now = 0.0;
uniform vec4 boat; // Place and heading. The water inside the hull is left out.
uniform float boat_there = 0.0;
uniform float murk = 0.9; // How fast things vanish below, per meter.
uniform vec3 murk_color = vec3(0.006, 0.010, 0.009);
uniform float calm = 1.0;
uniform vec2 drift = vec2(0.05, 0.02);
// The chamber at the bottom has windows, and a block in the middle.
uniform bool chamber = false;
uniform vec3 window_glow = vec3(0.0);
uniform sampler2D depths : hint_depth_texture, filter_nearest;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slopes(vec2 at, float far) {
	vec2 q = at + drift * now;
	vec2 s = vec2(0.0);
	s += vec2(0.8, 0.6) * cos(dot(q, vec2(0.8, 0.6)) * 2.3 + now * 0.8) * 0.010;
	s += vec2(-0.5, 0.87) * cos(dot(q, vec2(-0.5, 0.87)) * 4.1 - now * 1.1) * 0.010;
	s += vec2(0.97, -0.24) * cos(dot(q, vec2(0.97, -0.24)) * 7.3 + now * 1.7) * 0.008 / (1.0 + far * 0.04);
	s += vec2(-0.2, -0.98) * cos(dot(q, vec2(-0.2, -0.98)) * 13.0 + now * 2.3) * 0.006 / (1.0 + far * 0.12);
	return s * calm;
}

vec3 lit(vec3 at, vec3 facing) {
	vec3 sum = vec3(0.02, 0.022, 0.024);
	for (int i = 0; i < lamp_count; i++) {
		vec3 to = lamps[i].xyz - at;
		float d = length(to);
		sum += flame * lamps[i].w * (0.3 + 0.7 * max(dot(facing, to / max(d, 0.01)), 0.0)) * 2.4 / (1.0 + 0.55 * d * d);
	}
	return sum;
}

void fragment() {
	if (boat_there > 0.5) {
		vec2 off = world.xz - boat.xy;
		float along = dot(off, boat.zw);
		float across = dot(off, vec2(-boat.w, boat.z));
		float wide = 0.56 * (1.0 - pow(clamp(abs(along + 0.1) / 1.72, 0.0, 1.0), 2.6));
		if (abs(along + 0.1) < 1.72 && abs(across) < wide) {
			discard;
		}
	}
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 way = world - eye;
	float far = length(way);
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
	// Where the ray lands.
	vec3 reach = (mix(box_min, box_max, step(0.0, ray)) - world) / (ray + vec3(0.00001) * sign(ray + 0.000001));
	float t = min(reach.x, min(reach.y, reach.z));
	vec3 facing = t == reach.x ? vec3(-sign(ray.x), 0.0, 0.0) : (t == reach.y ? vec3(0.0, -1.0, 0.0) : vec3(0.0, 0.0, -sign(ray.z)));
	vec3 tint = stone_tint;
	if (column_radius > 0.0) {
		vec2 flat_way = ray.xz;
		float a = dot(flat_way, flat_way);
		for (int i = 0; i < 25; i++) {
			vec2 c = columns.xy + columns.zw * vec2(float(i % 5), float(i / 5));
			vec2 o = world.xz - c;
			float half_b = dot(o, flat_way);
			float inside = half_b * half_b - a * (dot(o, o) - column_radius * column_radius);
			if (inside > 0.0) {
				float hit = (-half_b - sqrt(inside)) / a;
				if (hit > 0.0 && hit < t && world.y + ray.y * hit < box_max.y - 1.8) {
					t = hit;
					vec2 out_way = (o + flat_way * hit) / column_radius;
					facing = vec3(out_way.x, 0.0, out_way.y);
					tint = vec3(0.7, 1.0, 1.35);
				}
			}
		}
	}
	vec3 glow = vec3(0.0);
	if (chamber) {
		vec3 inverse_ray = 1.0 / (ray + vec3(0.00001));
		vec3 near = (vec3(-8.0, world.y - 1.0, -5.5) - world) * inverse_ray;
		vec3 away = (vec3(8.0, box_max.y, 1.3) - world) * inverse_ray;
		vec3 first = min(near, away);
		vec3 last = max(near, away);
		float enter = max(first.x, first.z);
		if (enter > 0.0 && enter < min(last.x, last.z) && enter < t) {
			t = enter;
			facing = first.x > first.z ? vec3(-sign(ray.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(ray.z));
		}
	}
	vec3 at = world + ray * t;
	if (chamber) {
		float high = at.y - box_min.y;
		float along = 9.0;
		if (facing.x != 0.0 && abs(at.x) > 19.0) {
			along = abs(at.z + 1.15 - 4.1 * clamp(round((at.z + 1.15) / 4.1), 0.0, 3.0));
		} else if (facing.z < 0.0 && at.z > 14.0) {
			along = abs(abs(at.x) - 7.65 - 4.1 * clamp(round((abs(at.x) - 7.65) / 4.1), 0.0, 2.0));
		}
		glow = window_glow * mix(vec3(1.0, 0.9, 0.68), vec3(0.66, 0.84, 0.86), high / 3.7) * (1.0 - smoothstep(1.75, 1.85, along)) * smoothstep(0.03, 0.08, along) * smoothstep(0.15, 0.25, high) * (1.0 - smoothstep(3.65, 3.75, high));
	}
	vec2 on = abs(facing.y) > 0.5 ? at.xz : (abs(facing.x) > abs(facing.z) ? at.zy : at.xy);
	vec3 seen = textureLod(stones, on * stone_scale, 1.5 + far * 0.06).rgb * tint * lit(at, facing) + glow;
	for (int i = 0; i < lamp_count; i++) {
		vec3 to = lamps[i].xyz - world;
		float s = dot(to, ray);
		if (s > 0.0 && s < t + 0.6) {
			vec3 miss = to - ray * s;
			float d = dot(miss, miss);
			seen += flame * lamps[i].w * (5.0 * exp(-d * 260.0) + 0.35 * exp(-d * 12.0));
		}
	}
	float mirror = 0.09 + 0.91 * pow(1.0 - clamp(-dot(way, up), 0.0, 1.0), 2.9);
	// How much water lies between here and what is behind.
	vec4 behind_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	float thick = max(length(behind_view.xyz / behind_view.w) - length(VERTEX), 0.0);
	float veil = 1.0 - exp(-thick * murk);
	vec3 body = murk_color * (0.4 + lit(world, vec3(0.0, 1.0, 0.0)) * 1.4);
	float solid = 1.0 - (1.0 - veil) * (1.0 - mirror);
	solid *= smoothstep(0.0, 0.03, thick);
	ALBEDO = (body * veil * (1.0 - mirror) + seen * mirror) / max(1.0 - (1.0 - veil) * (1.0 - mirror), 0.001);
	ALPHA = solid;
}
