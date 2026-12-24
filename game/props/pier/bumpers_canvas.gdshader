shader_type spatial;
render_mode cull_disabled;
// The Tea Party's torn canvas. It stirs while the ride runs under it.
uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float stir = 0.0;

void vertex() {
	float loose = UV.y * UV.y;
	VERTEX.y += (sin(UV.x * 50.0 + TIME * 2.1) + sin(UV.x * 88.0 - TIME * 3.3)) * loose * (0.006 + 0.022 * stir);
}

void fragment() {
	vec4 cloth = texture(picture, UV);
	ALBEDO = cloth.rgb;
	ALPHA = cloth.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	BACKLIGHT = cloth.rgb * 0.35;
}
