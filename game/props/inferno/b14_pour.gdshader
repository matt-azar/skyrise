shader_type spatial;
// Water that runs thinly over the edge of the shaft and falls past the levels below. UV.y counts meters down.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "b14_lamps.gdshaderinc"

uniform float seed = 0.0;
varying float down;

void vertex() {
	down = UV.y;
	float sway = down * down * 0.0012;
	VERTEX.x += (grain2(vec2(TIME * 0.35 + seed, down * 0.12)) - 0.5) * sway * 1.6;
}

void fragment() {
	float x = UV.x * 2.4;
	float fallen = sqrt(down * 0.204); // Seconds, as anything falls.
	float loose = clamp(down * 0.09, 0.0, 1.0); // A sheet at first, then threads, then drops.
	float threads = grain2(vec2(x * 9.0 + seed + 0.5 * grain2(vec2(x * 3.0, fallen * 3.0 - TIME)), (fallen - TIME) * 2.3));
	float drops = grain2(vec2(x * 26.0 + seed * 3.0, (fallen - TIME) * 13.0));
	float body = mix(0.42 + 0.4 * threads, smoothstep(0.45, 0.8, threads) * smoothstep(0.35, 0.75, drops), loose);
	float side = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	float gone = smoothstep(24.5, 15.0, down);
	vec3 color = mix(vec3(0.050, 0.072, 0.062), vec3(0.020, 0.028, 0.026), clamp(down * 0.12, 0.0, 1.0));
	color += LAMP * 0.10 * exp(-down * 0.8) * threads;
	ALBEDO = color * body * side * gone * mix(1.0, 1.7, smoothstep(0.55, 0.85, threads));
}
