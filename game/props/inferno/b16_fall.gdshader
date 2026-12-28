shader_type spatial;
// Where the channel runs over the edge of the shaft: a thread of fire that breaks into drops and goes dark on its way down.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(finale_grain, (i + f + 0.5) / GRAIN_DOTS, 0.0).r;
}

void fragment() {
	float down = UV.y;
	float fallen = sqrt(down * 0.28);
	float loose = clamp(down * 0.16, 0.0, 1.0);
	float wide = mix(0.9, 0.55, clamp(down * 0.7, 0.0, 1.0));
	float x = (UV.x - 0.5) / wide;
	float threads = soft(vec2(UV.x * 13.0 + soft(vec2(UV.x * 4.0, fallen * 4.0 - TIME * 1.6)), (fallen - TIME * 0.8) * 3.0));
	float drops = soft(vec2(UV.x * 34.0, (fallen - TIME * 0.8) * 16.0));
	float body = mix(0.35 + 0.8 * threads, smoothstep(0.55, 0.85, threads) * smoothstep(0.45, 0.8, drops) * 1.8, loose);
	body *= smoothstep(0.5, 0.36, abs(x));
	float heat = clamp(1.05 - down * 0.075, 0.0, 1.0);
	vec3 color = mix(vec3(0.7, 0.03, 0.003), vec3(1.8, 0.52, 0.07), clamp(heat * (0.35 + threads), 0.0, 1.0));
	ALBEDO = color * body * heat * smoothstep(14.0, 9.0, down);
}
