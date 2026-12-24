shader_type spatial;
// Algae on a tank's glass, lit from the water behind it. The mask says how
// thick it still is; the picture's alpha says where it holds on longest.
render_mode cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D algae : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D hand : filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(6.2, 2.4);
uniform vec2 hand_at = vec2(0.0); // From the middle, in meters.
uniform float hand_size = 0.25;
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
	// The hand is on the far side, so nothing done here moves it.
	vec2 print = (at - hand_at) / hand_size + 0.5;
	print.y = clamp(print.y, 0.0, 1.0);
	float palm = texture(hand, print).r * step(0.0, print.x) * step(print.x, 1.0) * step(0.001, print.y) * step(print.y, 0.999);
	palm *= (1.0 - cover) * 0.5;
	ALBEDO = mix(color, vec3(0.75, 0.82, 0.72), palm / max(palm + cover, 0.001)) * 0.7;
	EMISSION = (color * color * 2.6 * through * cover + vec3(0.5, 0.62, 0.5) * palm * 0.5) * light * light_power;
	ROUGHNESS = 0.32;
	SPECULAR = 0.2;
	ALPHA = clamp(cover + palm + film, 0.0, 1.0);
}
