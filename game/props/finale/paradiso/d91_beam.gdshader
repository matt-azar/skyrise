shader_type spatial;
// One of the shafts of white light in dust. The mesh is only the box that is looked through. For each dot
// the way through the light is worked out from how near it passes to the middle, so it is the same from
// outside and from within, and soft everywhere: a fine bright core, streaks of dust, and a wide faint veil.
// Rock hides only the light behind it. On Low it is instead as far away as its core, or a little nearer, and
// ends in a hard line where it meets the rock.
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D seen_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float ground = 1000.0; // How far below the core the ground is.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float half_long = 27.0; // The shaft runs along Y.
uniform float begin = 0.0; // How far from where the four meet it begins,
uniform float whole = 54.0; // and how long the whole arm is.
uniform float goes_on = 0.0; // 1 where another piece of the arm follows.
uniform float core_gain = 1.0;
uniform vec3 white : source_color = vec3(1.0, 0.95, 0.9);
uniform vec3 halo : source_color = vec3(1.0, 0.55, 0.5);
uniform float energy = 1.0;
uniform float pulse = -10.0; // How far along a wave of light is.
uniform vec3 who = vec3(0.0, -100.0, 0.0); // The player, in the world. The dust leaves them room.
uniform vec4 own = vec4(0.0, -100.0, 0.0, 0.0); // The player's own light, in the world, and how bright it is.
uniform vec3 gold : source_color = vec3(1.0, 0.5, 0.1);

varying vec3 there;
// The eye, the player and their light, as the shaft has them.
varying flat vec3 from;
varying flat vec3 me;
varying flat vec3 mine;

void vertex() {
	there = VERTEX;
	mat4 back = inverse(MODEL_MATRIX);
	from = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	me = (back * vec4(who, 1.0)).xyz;
	mine = (back * vec4(own.xyz, 1.0)).xyz;
}

// How much light there is at a distance along the arm.
float along(float s) {
	float u = clamp(s / whole, 0.0, 1.2);
	float joined = smoothstep(-1.6, 1.6, s - begin) * mix(1.0, smoothstep(1.6, -1.6, s - begin - half_long * 2.0), goes_on);
	float wave = 2.2 * exp(-pow(abs((s - pulse) * 0.22), 2.0)) * step(0.0, pulse);
	return joined * (mix(1.0, 0.3, u) + 1.1 * exp(-u * 11.0) + wave) * smoothstep(1.03, 0.72, u);
}

float near_eye(float k) {
	return smoothstep(0.4, 6.0, k) * mix(0.07, 1.0, smoothstep(5.0, 48.0, k)); // Seen from near it must leave room for the rest.
}

void fragment() {
	vec3 way = normalize(there - from);
	float stop = way.z < -0.0001 ? max((-ground - from.z) / way.z, 0.0) : 100000.0;
	bool soft = finale_detail > 0.25;
	if (soft) {
		vec4 rock = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(seen_depth, SCREEN_UV, 0.0).r, 1.0);
		stop = min(stop, length(rock.xyz) / max(abs(rock.w), 0.000001));
	}
	float aslant = max(1.0 - way.y * way.y, 0.0006);
	float middle = -dot(from.xz, way.xz) / aslant; // Where the way passes nearest to the core.
	float slant = sqrt(max(aslant, 0.0));
	float s_middle = clamp(from.y + way.y * max(middle, 0.0) + half_long + begin, begin, begin + half_long * 2.0);
	float broad = mix(7.5, 3.2, sqrt(clamp(s_middle / whole, 0.0, 1.0)));
	// Low looks in fewer places and closer to the core, and what is cut off fades out first.
	bool is_low = finale_detail < 0.25;
	float reach = broad * (is_low ? 1.9 : 2.4) / slant;
	float low = max(middle - reach, 0.0);
	float high = middle + reach;
	float ends_a = (-half_long - 2.0 - from.y) / (abs(way.y) < 0.0001 ? 0.0001 : way.y);
	float ends_b = (half_long + 2.0 - from.y) / (abs(way.y) < 0.0001 ? 0.0001 : way.y);
	low = max(low, min(ends_a, ends_b));
	high = min(high, max(ends_a, ends_b));
	vec3 light = vec3(0.0);
	vec3 nearest = from + way * max(middle, 0.0);
	float aside = dot(nearest.xz, nearest.xz) / (broad * broad);
	if (high > low && low < stop && aside < (is_low ? 3.6 : 6.0)) {
		int steps = is_low ? 5 : 6 + int(5.0 * finale_detail);
		float size = (high - low) / float(steps);
		float t = TIME;
		float veil = 0.0;
		float streaks = 0.0;
		for (int i = 0; i < steps; i++) {
			float k = low + (float(i) + 0.5) * size;
			float seen = clamp((stop - k) / size + 0.5, 0.0, 1.0);
			if (seen <= 0.0) {
				break; // The rest is under the ground.
			}
			vec3 p = from + way * k;
			float s = p.y + half_long + begin;
			float u = clamp(s / whole, 0.0, 1.0);
			float wide = mix(7.5, 3.2, sqrt(max(u, 0.0)));
			float inner = mix(3.4, 1.4, sqrt(max(u, 0.0)));
			float r2 = dot(p.xz, p.xz);
			float much = along(s) * near_eye(k) * seen * size;
			float cloud = texture(dust, vec2(s * 0.017 - t * 0.0035, p.x * 0.06 + p.z * 0.045)).r;
			float a = texture(dust, vec2(s * 0.0032 - t * 0.0016, p.x * 0.052 + p.z * 0.037)).g;
			float both = a * 0.8 + 0.15;
			if (!is_low) {
				both = a * 0.55 + texture(dust, vec2(s * 0.0041 + t * 0.0021 + 0.37, p.z * 0.081 - p.x * 0.069)).g * 0.55;
			}
			float thread = pow(smoothstep(0.38, 0.95, both), 1.6);
			veil += exp(-r2 / (wide * wide)) * (0.25 + 1.15 * cloud * cloud + 0.5 * thread) * much;
			streaks += exp(-r2 / (inner * inner)) * (thread * (0.4 + 1.2 * cloud) + 0.03) * much * mix(0.3, 1.0, smoothstep(0.8, 3.0, distance(p, me)));
		}
		// The core is so fine that it is reckoned at once.
		float k = max(middle, 0.0);
		vec3 p = from + way * k;
		float s = p.y + half_long + begin;
		float fine = mix(0.42, 0.13, clamp(s / whole, 0.0, 1.0));
		float lively = 0.55 + 0.9 * texture(dust, vec2(s * 0.012 - t * 0.006, 0.31)).r;
		float core = exp(-dot(p.xz, p.xz) / (fine * fine)) * min(1.77 * fine / slant, 9.0) * core_gain * along(s) * near_eye(k) * smoothstep(-0.4, 0.4, stop - k) * lively;
		core *= smoothstep(0.10, 0.26, slant); // Seen along the shaft it has no nearest place, and would end in a round hole.
		veil = 1.0 - exp(-veil * 0.07);
		streaks = 1.0 - exp(-streaks * 0.36);
		core = 1.0 - exp(-core * 1.6);
		// Round the player's own light the white gives way, and the dust is gold.
		float in_here = own.w * step(length(mine.xz), 3.5) * along(mine.y + half_long + begin);
		float to_mine = max(dot(mine - from, way), 0.0);
		float off = distance(from + way * to_mine, mine);
		float warm = in_here * near_eye(to_mine) * smoothstep(-0.5, 0.5, stop - to_mine);
		float gap = 1.0 - 0.92 * clamp(warm * 1.5, 0.0, 1.0) * exp(-off * off * 0.12);
		// Thin light takes the red of the air behind it.
		light = halo * veil * 0.95 + (mix(halo, white, smoothstep(0.08, 0.6, streaks)) * streaks * 0.6 + white * core * 1.5) * gap;
		light += gold * warm * (exp(-off * off * 0.16) * 2.0 + exp(-off * 0.4) * 0.8);
		if (is_low) {
			light *= smoothstep(3.6, 2.4, aside);
		}
	}
	float depth = clamp(max(middle, 0.0), low, max(high, low));
	depth = soft ? 0.3 : max(depth - (ground < 100.0 ? 2.5 : 0.8), 0.3);
	vec4 on_screen = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + mat3(MODEL_MATRIX) * way * depth, 1.0);
	DEPTH = on_screen.z / on_screen.w;
	ALBEDO = light * energy;
	ALPHA = 1.0;
}
