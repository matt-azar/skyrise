shader_type spatial;
// Lit key caps and jewel lamps. Instance color is the tint; custom data is the
// middle of the cap on the legend sheet (x, y) and how brightly it is lit (z).

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec2 panel = vec2(1.0); // Meters.
uniform float has_sheet = 0.0;
uniform float dome = 0.0;

varying vec2 at;
varying float lit;

void vertex() {
	at = INSTANCE_CUSTOM.xy + vec2(VERTEX.x, -VERTEX.y) / panel;
	lit = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec3 ink = mix(vec3(1.0), texture(sheet, at).rgb, has_sheet);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb * ink * 0.3;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	// A lamp behind plastic is brightest in the middle.
	EMISSION = COLOR.rgb * ink * lit * mix(1.0, pow(face, 2.0) * 1.7 + 0.2, dome);
}
