shader_type spatial;
// A bank of mist and driven snow before Lucifer. It parts for whoever comes near.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D frost : repeat_enable, filter_linear_mipmap;
uniform vec3 color = vec3(0.016, 0.040, 0.074);
uniform vec2 heart; // Lucifer's x and z.
uniform float strength = 1.0;
uniform float seed = 0.0;
uniform float blown = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	float near = smoothstep(44.0, 104.0, distance(CAMERA_POSITION_WORLD.xz, heart));
	vec2 way = vec2(TIME * 0.006, TIME * -0.0025);
	float thick = texture(frost, UV * vec2(1.1, 0.55) + way + seed).b * 0.65 + texture(frost, UV * vec2(2.6, 1.3) - way * 1.7 + seed * 2.0).b * 0.45;
	float shape = pow(max(1.0 - length(p * 2.0), 0.0), 0.7);
	ALBEDO = color * (0.8 + 0.5 * thick);
	ALPHA = clamp(shape * (0.55 + 0.9 * thick) * near * strength, 0.0, 0.96);
}
