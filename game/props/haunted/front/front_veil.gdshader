shader_type canvas_item;
// Black lace close to the eyes: a net, sprigs in it, and dark edges.
void fragment() {
	vec2 p = FRAGCOORD.xy * SCREEN_PIXEL_SIZE.y;
	vec2 net = abs(fract(vec2(p.x + p.y, p.x - p.y) * 46.0) - 0.5);
	float thread = smoothstep(0.44, 0.5, max(net.x, net.y));
	vec2 cell = fract(p * vec2(5.0) + vec2(0.0, 0.5 * step(1.0, mod(p.x * 5.0, 2.0)))) - 0.5;
	float around = atan(cell.y, cell.x);
	float sprig = 1.0 - smoothstep(0.0, 0.02, length(cell) - 0.07 - 0.055 * abs(cos(around * 2.5)));
	float edge = smoothstep(0.35, 0.95, length(UV - vec2(0.5)) * 1.35);
	COLOR = vec4(0.01, 0.008, 0.014, clamp(0.3 + thread * 0.2 + sprig * 0.26 + edge * 0.5, 0.0, 0.95));
}
