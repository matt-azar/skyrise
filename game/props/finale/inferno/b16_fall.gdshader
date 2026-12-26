shader_type spatial;
// The brook where it goes over the cliff, "making a horrible crashing under us".
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "b16_fire.gdshaderinc"

uniform float seed = 0.0;
uniform float thin = 0.0; // The outer sheets are spray.

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float down = UV.y; // Meters.
	float side = UV.x * 2.0 - 1.0;
	float fast = sqrt(max(down + 1.0, 0.0)) * 6.0; // It gets faster, so the streaks grow longer.
	float t = fast - TIME * 7.5;
	float x = side * mix(3.0, 6.5, smoothstep(0.0, 60.0, down));
	float strands = f_cloud(vec2(x * 3.4 + seed, t * 0.30)) * 0.5 + f_cloud(vec2(x * 8.5 - seed, t * 0.55 + 4.0)) * 0.32 + f_cloud(vec2(x * 19.0, t * 1.1 + seed)) * 0.18;
	float lumps = f_cloud(vec2(x * 0.9 + seed * 3.0, t * 0.16));
	float body = strands * 0.75 + lumps * 0.45;
	float edge = 1.0 - pow(abs(side), 2.5 - thin) + (strands - 0.5) * 0.9;
	float foam = pow(smoothstep(0.50, 0.90, body), 1.6);
	float open = smoothstep(0.0, 0.4, edge) * mix(1.0, smoothstep(0.42, 0.75, body), max(thin, smoothstep(10.0, 90.0, down) * 0.75));
	vec3 light = finale_key_a_color.rgb * 0.05 * smoothstep(150.0, 0.0, down) + finale_key_b_color.rgb * 0.04 * smoothstep(20.0, 140.0, down) + finale_sky.rgb * 0.35;
	vec3 color = mix(vec3(0.035, 0.004, 0.003), vec3(0.95, 0.40, 0.28), foam) * light * 1.0 + vec3(0.20, 0.008, 0.003) * (0.06 + foam) * exp(-down * 0.03);
	color *= 0.35 + 0.65 * smoothstep(0.35, 0.62, strands);
	ALBEDO = color;
	ALPHA = open * mix(0.96, 0.4, thin) * smoothstep(150.0, 118.0, down) * smoothstep(0.0, 0.7, down); // The brook goes on under its beginning.
}
