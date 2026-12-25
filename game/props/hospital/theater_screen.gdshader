shader_type spatial;
render_mode cull_disabled;
// Linen with a lantern slide thrown on it. `slide` is how far the next plate has come
// across, and `blur` how far the lens is from sharp.

uniform sampler2D now_plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D next_plate : source_color, filter_linear_mipmap, repeat_disable;
uniform float slide = 0.0;
uniform float blur = 0.0;
uniform float power = 0.0;
uniform float warmth = 0.0; // Before the lime is white.
uniform float now_clear = 0.0; // 1: plain glass instead of a plate.
uniform float next_clear = 0.0;
uniform float round_mask = 0.0;
uniform vec2 size = vec2(2.5, 2.3);
uniform float reach = 1.08; // Radius of the picture, in meters.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 plate(sampler2D sheet, float is_clear, vec2 at) {
	// `at` runs from -1 to 1 across the round picture.
	vec3 made = vec3(1.0);
	if (is_clear < 0.5) {
		made = vec3(0.0);
		float soft = blur * 0.10;
		float spin = hash(at * 91.0) * TAU * min(blur * 4.0, 1.0);
		for (int i = 0; i < 14; i++) {
			float far = sqrt((float(i) + 0.5) / 14.0) * soft;
			float turn = float(i) * 2.39996 + spin;
			vec2 uv = (at + vec2(cos(turn), sin(turn)) * far) * 0.56 * vec2(1.0, -1.0) + 0.5;
			made += textureLod(sheet, clamp(uv, 0.002, 0.998), blur * 3.0).rgb;
		}
		made /= 14.0;
	}
	float edge = 0.02 + blur * 0.10;
	return made * (1.0 - smoothstep(1.0 - edge, 1.0 + edge * 0.6, length(at)));
}

void fragment() {
	vec2 at = (UV - 0.5) * size * vec2(1.0, -1.0) / reach;
	vec3 picture = plate(now_plate, now_clear, at + vec2(slide * 2.3, 0.0));
	if (slide != 0.0) {
		picture += plate(next_plate, next_clear, at + vec2((slide - sign(slide)) * 2.3, 0.0));
	}
	float weave = 0.94 + 0.03 * sin(UV.x * size.x * 1900.0) + 0.03 * sin(UV.y * size.y * 1900.0);
	float flicker = 0.97 + 0.03 * sin(TIME * 11.0) * sin(TIME * 7.3);
	ALBEDO = vec3(0.60, 0.56, 0.47) * weave * mix(1.0, 0.3, clamp(power, 0.0, 1.0)); // Beside a bright picture, plain linen looks dark.
	ROUGHNESS = 0.95;
	EMISSION = picture * mix(vec3(1.0, 0.97, 0.90), vec3(1.0, 0.62, 0.25), warmth) * power * flicker * weave * (1.05 - 0.22 * dot(at, at));
}
