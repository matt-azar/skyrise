shader_type spatial;
// The player's eyelids, over everything but what is seen with the eyes shut. `shut` closes them from above
// and below. Light from the sun comes through them red.
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float shut : hint_range(0.0, 1.0) = 0.0;
uniform float sun : hint_range(0.0, 1.0) = 0.0; // How strong it stands before them.
uniform vec3 sun_way = vec3(1.0, 0.4, 0.0);

varying vec3 way;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
	vec4 there = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 0.5, 1.0);
	way = mat3(INV_VIEW_MATRIX) * (there.xyz / there.w);
}

void fragment() {
	vec2 q = SCREEN_UV * 2.0 - 1.0; // y grows downward.
	float bow = q.x * q.x;
	float lash = 0.012 * sin(q.x * 90.0 + sin(q.x * 31.0) * 2.0);
	float upper = mix(-1.45, 0.42, shut) - bow * mix(0.55, 0.10, shut);
	float lower = mix(1.45, 0.26, shut) + bow * mix(0.35, -0.10, shut);
	float soft = mix(0.30, 0.05, shut);
	float cover = max(smoothstep(-soft, soft, upper + lash - q.y), smoothstep(-soft, soft, q.y - lower));
	vec3 to = normalize(way);
	float slow = cloud(vec3(q * 1.6, TIME * 0.13)) * 0.6 + cloud(vec3(q * 4.3, TIME * 0.21 + 7.0)) * 0.4;
	float fine = grain(vec3(floor(FRAGCOORD.xy / 1.5), floor(TIME * 14.0)));
	vec3 dark = mix(vec3(0.006, 0.0015, 0.002), vec3(0.045, 0.008, 0.006), slow * slow);
	dark *= 0.65 + 0.7 * fine;
	float toward = pow(max(dot(to, normalize(sun_way)) * 0.5 + 0.5, 0.0), 2.0);
	vec3 lit = mix(vec3(0.30, 0.022, 0.008), vec3(1.0, 0.22, 0.05), toward) * (0.55 + 0.7 * slow) * (0.9 + 0.2 * fine);
	ALBEDO = mix(dark * (1.0 + 2.0 * toward), lit * 0.9, sun);
	ALPHA = clamp(cover, 0.0, 1.0);
}
