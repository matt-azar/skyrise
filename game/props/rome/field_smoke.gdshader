shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A column of smoke a long way off, bent by the wind.

#include "rome_weather.gdshaderinc"

uniform float seed = 0.0;

void fragment() {
	float up = 1.0 - UV.y;
	float bend = pow(up, 1.6) * 0.55;
	float x = (UV.x - 0.22 - bend) / mix(0.03, 0.24, up);
	float curl = value(vec2(x * 1.6 + seed, up * 7.0 - TIME * 0.12)) * 0.6 + value(vec2(x * 3.5 - seed, up * 16.0 - TIME * 0.2)) * 0.4;
	float body = smoothstep(1.0, 0.2, abs(x + (curl - 0.5) * 1.2));
	ALPHA = body * (0.35 + 0.65 * curl) * smoothstep(1.0, 0.55, up) * smoothstep(0.0, 0.05, up) * 0.75;
	vec3 ember = vec3(0.55, 0.2, 0.06) * smoothstep(0.16, 0.0, up);
	ALBEDO = vec3(0.045, 0.045, 0.055) + ember * (0.8 + 0.2 * sin(TIME * 4.0 + seed)) + vec3(0.1, 0.11, 0.14) * flash * 0.4;
}
