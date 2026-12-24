shader_type spatial;
// The paper labels of a bank of drawers: one sheet, and each label shows its own part of it.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 cells = vec2(12.0, 6.0);

varying vec2 place;

void vertex() {
	place = (UV + INSTANCE_CUSTOM.xy) / cells;
}

void fragment() {
	ALBEDO = texture(sheet, place).rgb;
	ROUGHNESS = 0.9;
	EMISSION = ALBEDO * 0.06;
}
