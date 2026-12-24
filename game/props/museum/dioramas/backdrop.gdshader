shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A diorama's painting. `level` dims it and `night` turns it blue.
uniform sampler2D painting : source_color, filter_linear_mipmap_anisotropic;
uniform float level = 1.0;
uniform float night = 0.0;

void fragment() {
	vec3 day = texture(painting, UV).rgb;
	float gray = dot(day, vec3(0.3, 0.55, 0.15));
	ALBEDO = mix(day, gray * vec3(0.13, 0.19, 0.34), night) * level;
}
