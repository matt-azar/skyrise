shader_type spatial;
// A magnifying glass: draws what is behind it again, larger, with a bent rim.
render_mode unshaded, cull_disabled;

uniform sampler2D behind : hint_screen_texture, filter_linear, repeat_disable;
uniform float power = 2.4;

void fragment() {
	vec2 from_middle = UV - 0.5;
	float r = length(from_middle) * 2.0;
	if (r > 1.0) {
		discard;
	}
	mat2 steps = mat2(dFdx(UV), dFdy(UV)); // Pixels to places on the lens.
	mat2 screen_steps = mat2(dFdx(SCREEN_UV), dFdy(SCREEN_UV));
	vec2 away = screen_steps * (inverse(steps) * from_middle);
	vec2 middle = SCREEN_UV - away;
	float shrink = mix(1.0 / power, 0.95, pow(r, 5.0));
	vec2 split = away * 0.012 * r * r;
	vec2 look = middle + away * shrink;
	vec3 seen = vec3(textureLod(behind, look + split, 0.0).r, textureLod(behind, look, 0.0).g, textureLod(behind, look - split, 0.0).b);
	ALBEDO = seen * (1.0 - 0.45 * smoothstep(0.86, 1.0, r)) + vec3(0.03, 0.035, 0.04) * smoothstep(0.5, 0.0, distance(UV, vec2(0.32, 0.28)));
}
