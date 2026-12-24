shader_type spatial;
render_mode cull_disabled;
// Tent cloth made by tools/rome/camp_cloth.py. A point's color is its tint, and its alpha
// how much of the light inside shines through.

uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float strip = 0.92; // How wide the cloth was woven, in meters.
uniform vec3 lamplight : source_color = vec3(1.0, 0.56, 0.22);
uniform float through = 0.62;

void fragment() {
	vec3 cloth = texture(weave, UV * 1.4).rgb;
	float across = fract(UV.x / strip);
	float seam = smoothstep(0.012, 0.004, abs(across - 0.03)) * 0.5 + smoothstep(0.03, 0.0, across) * 0.25;
	float stitch = smoothstep(0.006, 0.002, abs(across - 0.045)) * step(0.4, fract(UV.y * 26.0));
	float grain = dot(cloth, vec3(0.333));
	ALBEDO = COLOR.rgb * (0.45 + grain * 1.15) * (1.0 - seam * 0.6) + stitch * 0.05;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	NORMAL_MAP = texture(weave_normal, UV * 1.4).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	float shine = COLOR.a * COLOR.a * (1.6 - COLOR.a * 0.6);
	EMISSION = lamplight * COLOR.rgb * 2.0 * shine * through * (0.55 + grain) * (1.0 - seam) * (FRONT_FACING ? 1.0 : 0.3);
}
