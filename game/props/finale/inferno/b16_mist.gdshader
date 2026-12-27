shader_type spatial;
// b10_mist.gdshader, for sheets that the player walks past: seen along its face a sheet fades, where it would end in a hard upright line.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4);
uniform float bright = 1.0;
uniform float thick = 0.5;
uniform float seed = 0.0;
uniform float wide = 9.0; // How many banks lie side by side in it.
uniform sampler2D depths : hint_depth_texture, filter_linear;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.55);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(wide, 1.6) + seed;
	float drift = TIME * 0.035;
	float body = cloud(p + vec2(drift, 0.0) + cloud(p * 1.7 - drift) * 0.8) * 0.6 + cloud(p * 2.6 + vec2(-drift * 1.6, drift)) * 0.28 + cloud(p * 6.0 + drift * 2.0) * 0.12;
	float side = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float rises = UV.y + (cloud(p * vec2(1.3, 0.0) + drift) - 0.5) * 0.55 + (cloud(p * vec2(4.0, 1.5) - drift) - 0.5) * 0.3;
	float high = smoothstep(0.1, 0.85, rises) * smoothstep(1.0, 0.7, UV.y); // Thickest a little over the water.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	float room = -behind.z / behind.w + VERTEX.z;
	float along = smoothstep(0.06, 0.42, abs(dot(normalize(VERTEX), normalize(NORMAL))));
	ALBEDO = color * bright * (0.7 + 0.6 * body);
	ALPHA = thick * smoothstep(0.25, 0.8, body * high + high * 0.25) * side * along * smoothstep(1.0, 8.0, -VERTEX.z) * smoothstep(0.0, 2.0, room);
}
