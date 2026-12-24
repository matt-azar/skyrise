shader_type spatial;
// The surface from below. Straight up there is a bright round window with the hall
// in it. Past its edge the water is a mirror of the pool.
render_mode unshaded, cull_front, shadows_disabled;

#include "pool_water.gdshaderinc"

varying vec3 world;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(at.xz);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The hall as a swimmer sees it, near enough: ceiling, lights, windows, walls.
vec3 hall(vec3 from, vec3 way) {
	float up = max(way.y, 0.05);
	vec3 at = from + way * ((11.75 - from.y) / up);
	vec3 paper = vec3(0.60, 0.60, 0.58);
	if (at.x > 8.0 && at.x < 18.2 && abs(at.z) < 13.2) {
		// Long lights, as in tools/floors/gym_pool.py
		float row = min(min(abs(at.x - 10.6), abs(at.x - 13.1)), abs(at.x - 15.6));
		float along = abs(fract((at.z + 13.2) / 4.4) - 0.5) * 4.4;
		float lit = (1.0 - smoothstep(0.13, 0.2, row)) * (1.0 - smoothstep(1.5, 1.6, along));
		return paper * 0.75 + above_color * above * lit * 5.0;
	}
	vec3 low = from + way * ((7.75 - from.y) / up);
	if (low.x > 18.2 && low.x < 20.0) {
		return vec3(0.02, 0.09, 0.30);
	}
	float glass = low.x > 18.0 ? step(0.25, fract(low.z / 3.0)) : 0.0;
	return mix(paper * 0.5, vec3(0.05, 0.10, 0.2), glass);
}

void fragment() {
	vec3 base = vec3(0.0, ground, 0.0);
	vec3 at = world - base;
	vec3 eye = CAMERA_POSITION_WORLD - base;
	vec3 way = normalize(at - eye);
	float away = length(at - eye);
	vec2 slope = lean(at.xz) * 1.15;
	slope *= 1.0 - smoothstep(6.0, 26.0, away) * 0.6;
	vec3 down = normalize(vec3(slope.x, -1.0, slope.y));
	vec3 out_way = refract(way, down, 1.33);
	vec3 back = reflect(way, down);
	back.y = min(back.y, -0.02);
	back = normalize(back);
	// Where the mirrored line of sight meets the basin.
	vec3 reach = mix((LOW - at) / back, (HIGH - at) / back, step(vec3(0.0), back));
	float side = min(reach.x, reach.z);
	float t = min(side, (0.28 - at.y) / back.y);
	for (int i = 0; i < 2; i++) {
		t = min(side, (bottom_at(at.z + back.z * t) - at.y) / back.y);
	}
	t = max(t, 0.0);
	vec3 there = at + back * t;
	vec3 normal = t < side ? vec3(0.0, 1.0, 0.0) : reach.x < reach.z ? vec3(-sign(back.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(back.z));
	float width = (away + t) * 0.0025;
	vec3 mirrored = tile_color(there, normal, width) * light_under(there, normal, log2(max(width * 140.0, 1.0)));
	mirrored *= exp(-LOSS * (t + away) * tint());
	vec3 glow;
	mirrored = mirrored * (1.0 - haze(at, there, t, glow)) + glow;
	float through = dot(out_way, out_way) < 0.01 ? 0.0 : 1.0;
	float facing = clamp(-dot(way, down), 0.0, 1.0);
	through *= smoothstep(0.66, 0.80, facing);
	vec3 seen = through > 0.0 ? hall(at, normalize(out_way)) * exp(-LOSS * away * tint()) : vec3(0.0);
	ALBEDO = mix(mirrored, seen, through);
}
