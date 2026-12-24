shader_type spatial;
// A printed sheet with tubes behind it: a little brighter in the middle than at the ends.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float glow = 1.0;

void fragment() {
	vec3 ink = texture(sheet, UV).rgb;
	ALBEDO = ink * 0.6;
	EMISSION = ink * ink * glow;
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
}
