shader_type spatial;
render_mode unshaded;
// Shows the picture from the other side of the glass, and the fog on it.
uniform sampler2D view : source_color, filter_linear;
uniform sampler2D wiped : filter_linear, repeat_disable;
uniform float fog = 0.0;
uniform float bright = 1.45;
uniform float panes = 3.0;

void fragment() {
	vec2 at = vec2(1.0 - UV.x, UV.y);
	float clear = texture(wiped, UV).r;
	float mist = fog * (1.0 - clear) * smoothstep(-0.25, 0.75, UV.y + fog * 0.7);
	vec3 seen = texture(view, at).rgb;
	if (mist > 0.01) { // A blurred look through wet glass.
		vec3 soft = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785;
			soft += texture(view, at + vec2(cos(a) * 0.25, sin(a)) * 0.05 * mist).rgb;
		}
		seen = mix(seen, soft / 8.0 * 0.45 + vec3(0.17, 0.158, 0.138), mist * 0.9);
	}
	float edge = abs(fract(UV.x * panes) - 0.5);
	ALBEDO = seen * bright * vec3(0.95, 0.99, 0.96) * mix(1.0, 1.12, smoothstep(0.485, 0.49, edge));
}
