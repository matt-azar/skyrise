shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A fluorescent screen: bright where the rays come through, blue as tungsten salts are.

uniform sampler2D tau : filter_linear_mipmap, repeat_disable;
uniform float level = 0.0;
uniform vec2 aim = vec2(0.0);
uniform float round_mask = 1.0;

float grain(vec2 at) {
	return fract(sin(dot(floor(at), vec2(12.9898, 78.233)) + floor(TIME * 24.0) * 3.7) * 43758.5453);
}

void fragment() {
	float a = texture(tau, UV - aim).r;
	float thick = a * a * 6.0;
	vec2 c = (UV - 0.5) * vec2(1.0, 1.25) * 2.0;
	float edge = mix(1.0, 1.0 - smoothstep(0.93, 0.99, length(c)), round_mask);
	float through = exp(-thick * 1.15);
	float flicker = 0.92 + 0.08 * sin(TIME * 75.0);
	ALBEDO = vec3(0.05, 0.19, 1.0) * (through * 1.5 + 0.05) * (0.86 + 0.22 * grain(UV * 260.0)) * level * flicker * edge;
	ALBEDO += vec3(0.25, 0.4, 0.5) * through * through * 0.35 * level * edge;
}
