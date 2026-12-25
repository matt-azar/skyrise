shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The soft shadow of a hand (or a visitor) in the light of the tube.

uniform sampler2D tau : filter_linear_mipmap, repeat_disable;
uniform float strength = 0.7;

void fragment() {
	float a = textureLod(tau, UV, 2.0).r;
	vec2 c = (UV - 0.5) * vec2(1.0, 1.25) * 2.0;
	float marks = max(smoothstep(0.88, 0.9, UV.y), smoothstep(0.8, 0.82, abs(UV.x * 2.0 - 1.0)) * (1.0 - smoothstep(0.2, 0.22, UV.y)));
	ALBEDO = vec3(0.025, 0.02, 0.03);
	ALPHA = smoothstep(0.17, 0.3, a) * strength * (1.0 - marks) * (1.0 - smoothstep(0.94, 1.0, length(c)));
}
