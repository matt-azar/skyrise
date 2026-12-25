shader_type spatial;
// The path of a garland of lights: each draws a tail of gold behind it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float turned = 0.0;
uniform float way = 1.0;
uniform float shown = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.3);

void fragment() {
	float s = UV.x * 12.0 - turned / 0.5235988 - 0.5;
	float back = way > 0.0 ? 1.0 - fract(s) : fract(s); // 0 at a light, 1 at the one before it.
	float y = (UV.y - 0.5) * 2.0;
	float thin = mix(0.16, 0.9, smoothstep(0.0, 0.7, back) * 0.35);
	float tail = pow(abs(1.0 - back), 2.2) * exp(-pow(abs(y / thin), 2.0) * 3.0);
	float threads = exp(-pow(abs((y - sin(back * 9.0) * 0.45 * back) * 14.0), 2.0)) + exp(-pow(abs((y + sin(back * 9.0) * 0.45 * back) * 14.0), 2.0));
	ALBEDO = color * (tail * 2.4 + threads * 0.7 * (1.0 - back * 0.7));
	ALPHA = shown;
}
