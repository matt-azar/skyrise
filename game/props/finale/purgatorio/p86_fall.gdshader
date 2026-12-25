shader_type spatial;
// Water that spills from the bowl of the fountain, and stands in it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform float falls = 1.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float n = falls > 0.5 ? lump(vec2(UV.x * 56.0, UV.y * 2.0 - TIME * 3.4)) * lump(vec2(UV.x * 131.0, UV.y * 5.0 - TIME * 5.0)) : pow(abs(lump(at.xz * 9.0 + TIME * vec2(0.7, 1.1)) * lump(at.zx * 7.0 - TIME * 0.9) * 1.6), 2.0);
	float body = falls > 0.5 ? smoothstep(0.16, 0.5, n) * smoothstep(1.0, 0.8, UV.y) + 0.05 : n + 0.10;
	ALBEDO = (finale_sky.rgb * 0.55 + finale_key_b_color.rgb * 0.22) * body;
}
