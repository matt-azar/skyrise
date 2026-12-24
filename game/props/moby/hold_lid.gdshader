shader_type spatial;
// The lid of Queequeg's coffin: dark island wood with a chart of the heavens cut in it.
uniform sampler2D carving : filter_linear_mipmap_anisotropic;
uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
	vec2 dot_size = 1.0 / vec2(2048.0, 640.0);
	float cut = texture(carving, UV).r;
	float right = texture(carving, UV + vec2(dot_size.x * 1.5, 0.0)).r;
	float below = texture(carving, UV + vec2(0.0, dot_size.y * 1.5)).r;
	float grain = dot(texture(planks, UV * vec2(1.2, 0.52) + 0.07).rgb, vec3(0.34, 0.5, 0.16)) / 0.075;
	vec3 wood = vec3(0.047, 0.022, 0.013) * clamp(0.35 + 0.65 * grain, 0.3, 1.8);
	// Fresh wood shows paler at the bottom of a cut.
	ALBEDO = mix(wood, vec3(0.33, 0.19, 0.1) * clamp(0.6 + 0.4 * grain, 0.5, 1.4), smoothstep(0.1, 0.7, cut));
	ROUGHNESS = mix(0.45, 0.85, cut);
	SPECULAR = 0.35;
	NORMAL = normalize(NORMAL + TANGENT * (right - cut) * 0.55 + BINORMAL * (below - cut) * 0.55);
}
