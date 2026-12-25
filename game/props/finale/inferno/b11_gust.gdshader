shader_type spatial;
// Dust that the wind drives up along the ledge. `front` is how far a gust has come, from the
// far end of its stretch, and `strength` how hard it blows.
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float front : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color : source_color = vec3(0.62, 0.5, 0.9);

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.55);
}

float streak(vec2 p) {
	float f = fract(p.x);
	return mix(grain(p), grain(p + vec2(1.0, 0.0)), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float band = UV2.x * 91.0;
	float x = UV.x * 9.0 + TIME * (4.0 + fract(band) * 2.0);
	float dust = streak(vec2(x, band)) * 0.6 + streak(vec2(x * 3.1, band + 7.0)) * 0.4;
	dust = smoothstep(0.45, 0.95, dust);
	float reached = smoothstep(1.0 - front * 1.15, 1.0 - front * 1.15 + 0.15, UV.x);
	float across = sin(UV.y * PI);
	float ends = smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float here = max(strength, reached * step(front, 0.999) * 0.55);
	ALBEDO = color;
	ALPHA = dust * across * ends * here * 0.5;
}
