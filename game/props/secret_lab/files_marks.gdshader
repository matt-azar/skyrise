shader_type spatial;
render_mode cull_back;
// Stencils on crates: each picks its cell of the sheet.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
varying flat vec2 corner;

void vertex() {
	corner = vec2(mod(INSTANCE_CUSTOM.x, 8.0), floor(INSTANCE_CUSTOM.x / 8.0 + 0.01));
}

void fragment() {
	vec4 ink = texture(sheet, (corner + clamp(UV, 0.01, 0.99)) / vec2(8.0, 16.0));
	ALBEDO = ink.rgb;
	ALPHA = ink.a * 0.9;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.9;
}
