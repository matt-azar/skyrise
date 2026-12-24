shader_type spatial;
// Pictures behind glass, with a little picture-lamp light falling down them.
// UV is the place on the sheet and UV2 the place on the wall.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform float lamp = 0.35;
uniform float gloss = 0.32;

void fragment() {
	vec3 ink = texture(sheet, UV).rgb;
	ALBEDO = ink * 0.8;
	ROUGHNESS = gloss;
	SPECULAR = 0.35;
	float falls = mix(1.15, 0.5, smoothstep(0.0, 1.0, UV2.y)) * (1.0 - 0.45 * pow(abs(UV2.x - 0.5) * 2.0, 2.0));
	EMISSION = ink * vec3(1.0, 0.86, 0.66) * lamp * falls;
}
