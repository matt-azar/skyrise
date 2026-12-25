shader_type spatial;
// Algae on a tank's glass, lit from the water behind it. The mask says how
// thick it still is; the picture's alpha says where it holds on longest.
render_mode cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D algae : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 size = vec2(6.2, 2.4);
uniform vec3 light : source_color = vec3(0.6, 0.8, 0.55);
uniform float light_power = 0.5;

void fragment() {
	vec2 at = (UV - 0.5) * size;
	vec4 near = texture(algae, at / vec2(2.7, 1.35));
	vec4 fine = texture(algae, at / vec2(0.9, 0.45) + 0.37);
	float hold = near.a * 0.65 + fine.a * 0.35;
	float thick = texture(mask, UV).r;
	float cover = smoothstep(0.0, 0.32, thick * 1.45 - (1.0 - hold) * 0.75);
	cover = max(cover, smoothstep(0.55, 0.95, thick) * 0.985);
	vec3 color = mix(near.rgb, fine.rgb, 0.4);
	// Thinner growth lets more of the tank's light through.
	float through = (1.15 - near.a) * mix(1.0, 1.7, 1.0 - thick) * (0.55 + 0.75 * UV.x * (1.0 - UV.x) * 4.0) * (1.15 - 0.6 * UV.y);
	// Water left behind by the blade, only seen at a slant.
	float film = 0.035 * (1.0 - cover) * smoothstep(0.35, 0.75, fine.a);
	ALBEDO = color * 0.7;
	EMISSION = color * color * 2.6 * through * cover * light * light_power;
	ROUGHNESS = 0.32;
	SPECULAR = 0.2;
	ALPHA = clamp(cover + film, 0.0, 1.0);
}
