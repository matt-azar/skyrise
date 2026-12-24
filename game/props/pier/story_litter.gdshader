shader_type spatial;
render_mode cull_disabled;
// Scraps from the sheet of eight, each a little curled. INSTANCE_CUSTOM is cell, curl, shade.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
varying float shade;

void vertex() {
	float cell = floor(INSTANCE_CUSTOM.x * 7.99);
	float curl = INSTANCE_CUSTOM.y;
	VERTEX.y += curl * (VERTEX.x * VERTEX.x + VERTEX.z * VERTEX.z * 0.6) * 5.0;
	UV = (UV * 0.98 + 0.01 + vec2(mod(cell, 4.0), floor(cell / 4.0))) * 0.25;
	shade = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec4 dots = texture(sheet, UV);
	ALBEDO = dots.rgb * shade;
	ALPHA = dots.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.95;
}
