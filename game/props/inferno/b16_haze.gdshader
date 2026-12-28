shader_type spatial;
// Lit smoke and hot air over the slag. UV: meters along and up.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(finale_grain, (i + f + 0.5) / GRAIN_DOTS, 0.0).r;
}

void fragment() {
	float smoke = soft(vec2(UV.x * 0.9 + 0.4 * sin(TIME * 0.13 + UV.y), UV.y * 1.1 - TIME * 0.32)) * 0.6 + soft(vec2(UV.x * 2.3 + 9.0, UV.y * 2.2 - TIME * 0.55)) * 0.4;
	float up = exp(-UV.y * 1.25) * smoothstep(3.2, 1.6, UV.y);
	float seen = abs(dot(normalize(VIEW), NORMAL)); // Seen from its end it is thin.
	float ends = smoothstep(0.0, 1.5, UV.x);
	ALBEDO = mix(vec3(0.16, 0.012, 0.002), vec3(0.25, 0.042, 0.005), up) * up * (0.25 + 1.3 * smoke) * smoothstep(0.04, 0.4, seen) * ends;
}
