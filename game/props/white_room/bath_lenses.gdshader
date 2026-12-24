shader_type canvas_item;
// What the room looks like through each pair of spectacles in the wardrobe.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform int pair = 0;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = SCREEN_UV;
	vec3 plain = textureLod(screen, at, 0.0).rgb;
	vec3 seen = plain;
	if (pair == 0) { // For someone who needed them badly.
		seen = textureLod(screen, at, 4.6).rgb;
	} else if (pair == 1) { // For someone with a second pair of eyes.
		seen = 0.5 * (textureLod(screen, at + vec2(0.035, 0.012), 0.6).rgb + textureLod(screen, at - vec2(0.035, 0.012), 0.6).rgb);
	} else if (pair == 2) { // For someone whose eyes look sideways.
		float half_at = at.x < 0.5 ? (0.5 - at.x) * 2.0 : (at.x - 0.5) * 2.0;
		vec2 to = vec2(at.x < 0.5 ? 0.45 - half_at * 0.45 : 0.55 + half_at * 0.45, at.y);
		seen = textureLod(screen, to, 1.0).rgb * smoothstep(0.0, 0.12, half_at);
	} else if (pair == 3) { // For someone very much larger.
		vec2 from = at - 0.5;
		seen = textureLod(screen, 0.5 + from * (0.7 + 1.1 * dot(from, from)) * 1.55, 0.0).rgb;
		seen *= 1.0 - smoothstep(0.32, 0.5, length(from));
	}
	COLOR = vec4(mix(plain, seen, amount), 1.0);
}
