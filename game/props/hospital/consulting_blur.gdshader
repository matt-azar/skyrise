shader_type canvas_item;
// The room through a lens that may be wrong, inside a round eyepiece.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float blur = 0.0; // Radius, as a part of the picture's height.
uniform float eyepiece = 1.0; // 0 leaves out the black around the lens.
uniform float slip = 0.0; // A lens on its way in or out, from 0 to 1.

const int TAPS = 28;

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float level = clamp(log2(max(blur / SCREEN_PIXEL_SIZE.y * 0.34, 1.0)), 0.0, 5.0);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < TAPS; i++) {
		float turn = float(i) * 2.399963;
		float out_ = sqrt((float(i) + 0.5) / float(TAPS)) * blur;
		sum += textureLod(screen, SCREEN_UV + vec2(cos(turn), sin(turn)) * out_ / vec2(wide, 1.0), level).rgb;
	}
	vec3 color = sum / float(TAPS);
	vec2 at = (UV - 0.5) * vec2(wide, 1.0);
	float edge = smoothstep(0.012, 0.0, abs(at.x + 0.62 - slip * 1.24)) * step(0.001, slip) * step(slip, 0.999);
	color = mix(color, vec3(0.02, 0.022, 0.025), edge);
	float round_ = smoothstep(0.455, 0.475, length(at));
	float shade = 0.4 * smoothstep(0.3, 0.46, length(at));
	color *= 1.0 - max(round_, shade) * eyepiece;
	COLOR = vec4(color, 1.0);
}
