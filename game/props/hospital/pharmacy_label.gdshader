shader_type spatial;
// The paper labels of the drawers, all from one sheet. The instance's custom data
// is where its own begins on the sheet.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 part = vec2(0.142857, 0.0625);

varying vec2 place;

void vertex() {
	place = INSTANCE_CUSTOM.xy + UV * part;
}

void fragment() {
	ALBEDO = texture(sheet, place).rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
