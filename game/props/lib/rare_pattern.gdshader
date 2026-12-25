shader_type spatial;
// One letter out of the sheet of models, five to a row and two rows.

uniform sampler2D models : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float which = 0.0;

void fragment() {
	vec2 cell = vec2(mod(which, 5.0), floor(which / 5.0));
	ALBEDO = texture(models, (cell + clamp(UV, 0.01, 0.99)) / vec2(5.0, 2.0)).rgb;
	EMISSION = ALBEDO * 0.15;
	ROUGHNESS = 0.9;
}
