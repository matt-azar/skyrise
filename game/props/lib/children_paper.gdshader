shader_type spatial;
render_mode cull_disabled;
// A printed paper cutout: the picture on its face, plain card with a pencil mark or two behind.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float lantern = 0.0; // How much the warm, bright parts of the picture shine.
uniform vec3 back : source_color = vec3(0.86, 0.79, 0.64);

void fragment() {
	vec4 ink = texture(sheet, UV);
	ALPHA = ink.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// The print shows through a little from behind, and the card has a grain
	float through = dot(textureLod(sheet, UV, 2.0).rgb, vec3(0.33));
	ALBEDO = FRONT_FACING ? ink.rgb : back * (0.96 + 0.04 * sin(UV.y * 900.0) * sin(UV.x * 700.0)) * mix(0.62, 1.04, through);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	BACKLIGHT = vec3(0.22, 0.19, 0.14);
	if (FRONT_FACING) {
		float warm = smoothstep(0.12, 0.5, ink.r - ink.b) * smoothstep(0.45, 0.85, ink.r);
		EMISSION = ink.rgb * (0.05 + warm * lantern);
	}
}
