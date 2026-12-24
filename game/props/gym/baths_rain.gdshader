shader_type spatial;
// Falling water from a shower head: a cone of streaks. `level` runs from 0 to 1.
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix, unshaded;

uniform sampler2D waves : repeat_enable, filter_nearest_mipmap;
uniform float level = 1.0;
uniform float threads = 26.0;
uniform vec3 tint : source_color = vec3(0.72, 0.84, 0.86);

void fragment() {
	float thread = floor(UV.x * threads);
	float across = abs(fract(UV.x * threads) - 0.5) * 2.0;
	float seed = fract(sin(thread * 91.7) * 4375.5);
	float fall = fract(UV.y * (1.3 + seed) - TIME * (2.1 + seed * 1.3) + seed * 7.0);
	float drop = smoothstep(0.0, 0.25, fall) * smoothstep(1.0, 0.45, fall);
	float reach = smoothstep(level, level - 0.1, UV.y);
	ALBEDO = tint;
	ALPHA = (0.10 + 0.42 * drop) * smoothstep(1.0, 0.2, across) * step(0.25, seed) * reach;
}
