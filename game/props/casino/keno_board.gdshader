shader_type spatial;
render_mode specular_schlick_ggx;
// The keno board: eighty numbers on glass. `face` holds the numbers in red and the frames in
// green. A called number is lit from behind, and the player's own have a turquoise frame.
uniform sampler2D face : filter_linear_mipmap_anisotropic, hint_default_black;
uniform float lit[80];
uniform float mine[80];
uniform float chase = 0.0;

void fragment() {
	vec2 cell = floor(UV * vec2(10.0, 8.0));
	int which = clamp(int(cell.y) * 10 + int(cell.x), 0, 79);
	vec2 mask = texture(face, UV).rg;
	float on = lit[which];
	on = max(on, chase * step(fract((cell.x + cell.y) / 6.0 - TIME * 0.9), 0.34));
	vec3 glass = mix(vec3(0.012, 0.045, 0.06), vec3(1.0, 0.5, 0.13), on);
	vec3 ink = mix(vec3(0.42, 0.38, 0.29), vec3(0.09, 0.02, 0.01), on);
	vec3 color = mix(glass, ink, mask.r);
	color = mix(color, mix(vec3(0.3, 0.21, 0.09), vec3(0.15, 1.0, 0.9), mine[which]), mask.g);
	ALBEDO = color * 0.35;
	ROUGHNESS = 0.18;
	float glow = mix(0.5, 1.5, on) + mask.g * mine[which] * 0.7;
	EMISSION = color * glow;
}
