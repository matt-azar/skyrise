shader_type spatial;
// The body of the fire behind its sheets: red, slow, and dark in places, so that nothing beyond it can be seen.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D flames : repeat_disable, filter_linear_mipmap;
uniform float across = 15.0;
uniform float tall = 14.0;
uniform float bright = 1.0;

varying vec2 at;

void vertex() {
	float up = 1.0 - UV.y;
	at = vec2(UV.x * across, up * tall);
	VERTEX.y -= (1.0 - up) * 4.0 * smoothstep(6.0, 3.0, at.x);
	VERTEX.z -= 2.4 * pow(abs(up), 1.6);
}

float lump(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(floor(i + vec2(1, 0) + 0.5), vec2(127.1, 311.7)), dot(floor(i + vec2(0, 1) + 0.5), vec2(127.1, 311.7)), dot(floor(i + vec2(1, 1) + 0.5), vec2(127.1, 311.7)))) * 43758.55);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = at * vec2(0.55, 0.32) - vec2(0.0, TIME * 1.1);
	float n = lump(p + lump(p * 1.7 + TIME * 0.3)) * 0.6 + lump(p * 2.6 - vec2(0.0, TIME * 0.8)) * 0.4;
	float up = at.y / tall;
	float body = smoothstep(up * 1.25 - 0.35, up * 1.25 + 0.25, n) * smoothstep(0.0, 1.2, at.x) * smoothstep(0.0, 2.5, across - at.x) * smoothstep(1.0, 0.7, up);
	vec3 color = mix(vec3(0.10, 0.012, 0.004), vec3(0.62, 0.10, 0.012), pow(abs(n), 1.6) * (1.0 - up * 0.7)) + vec3(1.1, 0.42, 0.07) * exp(-at.y * 0.6) * n;
	float near = smoothstep(0.15, 0.9, -VERTEX.z);
	ALBEDO = color * body * bright * near;
	ALPHA = body * near;
}
