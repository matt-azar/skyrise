shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// An exhalation with its tail: the head is at UV.x = 1, and it moves that way.
uniform float bright = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float back = 1.0 - UV.x;
	float off = abs(UV.y - 0.5) * 2.0;
	float wide = mix(0.16, 0.75, back) * smoothstep(1.0, 0.7, back);
	float tail = smoothstep(wide, 0.0, off) * pow(1.0 - back, 2.2);
	float thread = 0.6 + 0.4 * sin(UV.y * 60.0 + sin(back * 20.0 - TIME * 30.0));
	vec2 cell = floor(vec2(back * 60.0 - TIME * 40.0, UV.y * 9.0));
	float spark = step(0.955, hash(cell)) * smoothstep(0.9, 0.2, off) * (1.0 - back);
	float head = exp(-(pow((back - 0.035) * 34.0, 2.0) + pow(off * 5.0, 2.0)));
	vec3 color = mix(vec3(0.35, 0.5, 1.0), vec3(1.0, 0.93, 0.75), tail);
	ALBEDO = (color * tail * thread * 0.9 + vec3(1.0, 0.8, 0.5) * spark * 0.8 + vec3(1.0, 0.97, 0.9) * head * 3.0) * bright;
	ALPHA = clamp(tail + spark + head, 0.0, 1.0);
}
