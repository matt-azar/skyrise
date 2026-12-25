shader_type spatial;
// The light in the dusty air, cut up by the wheel. It walks through the air from the eye and adds up what is lit.
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "b13_wheel.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform vec3 light = vec3(0.0, 44.0, -16.0); // Where it comes from, in the world.
uniform vec3 color : source_color = vec3(1.0, 0.82, 0.5);
uniform float strength = 0.05;
uniform vec3 hole = vec3(0.0, 33.0, -12.0); // Of the opening, and how wide it is.
uniform float hole_wide = 8.6;
uniform vec3 low = vec3(-29.0, -1.0, -29.0);
uniform vec3 high = vec3(29.0, 43.0, 29.0);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	vec3 way = normalize(at - CAMERA_POSITION_WORLD);
	float far = length(seen.xyz / seen.w);
	vec3 a = (low - CAMERA_POSITION_WORLD) / way;
	vec3 b = (high - CAMERA_POSITION_WORLD) / way;
	vec3 first = min(a, b);
	vec3 last = max(a, b);
	float from = max(max(first.x, max(first.y, first.z)), 0.0);
	float to = min(min(last.x, min(last.y, last.z)), far);
	float total = 0.0;
	if (to > from) {
		float pace = (to - from) / 10.0;
		vec2 turned = wheel_way();
		float start = fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))));
		for (int i = 0; i < 10; i++) {
			vec3 p = CAMERA_POSITION_WORLD + way * (from + pace * (float(i) + mix(0.25, 0.75, start)));
			vec3 up = light - p;
			vec2 past = p.xz - hole.xz - vec2(0.0, (hole.y - p.y) * 0.1);
			float column = exp(-dot(past, past) / 42.0);
			vec2 through = (p + up * ((hole.y - p.y) / up.y)).xz - hole.xz;
			float inside = column + 0.09 * exp(-dot(through, through) / (hole_wide * hole_wide) * 2.2);
			if (inside > 0.01) {
				total += inside * wheel_passes(p, light, turned) * (0.25 + 0.6 * smoothstep(0.0, 27.0, p.y) + 5.0 * smoothstep(27.0, 41.0, p.y)) * pace;
			}
		}
	}
	ALBEDO = color * total * strength;
}
