shader_type canvas_item;
// Warms the picture and lets it sway, softest in the middle.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;

void fragment() {
	vec2 out_from = SCREEN_UV - 0.5;
	float edge = dot(out_from, out_from);
	vec2 sway = vec2(sin(TIME * 0.7 + SCREEN_UV.y * 3.0), cos(TIME * 0.53 + SCREEN_UV.x * 2.6));
	vec2 at = SCREEN_UV + sway * 0.006 * amount * (0.3 + 2.0 * edge) - out_from * 0.012 * amount;
	vec2 split = out_from * 0.006 * amount * edge * 4.0;
	vec3 color = vec3(texture(screen, at + split).r, texture(screen, at).g, texture(screen, at - split).b);
	vec3 warm = color * vec3(1.07, 1.0, 0.88) + vec3(0.018, 0.008, 0.0);
	warm *= 1.0 - edge * 0.5;
	COLOR = vec4(mix(color, warm, amount), 1.0);
}
