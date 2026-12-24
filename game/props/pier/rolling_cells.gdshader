shader_type spatial;
// One card out of the sheet of cards. Each copy says which in its custom data.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
const vec2 GRID = vec2(8.0, 2.0);

varying flat vec2 cell;

void vertex() {
	cell = vec2(mod(INSTANCE_CUSTOM.x, GRID.x), floor(INSTANCE_CUSTOM.x / GRID.x));
}

void fragment() {
	ALBEDO = texture(sheet, (cell + UV) / GRID).rgb;
	ROUGHNESS = 0.85;
}
