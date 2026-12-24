shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// A small whale-oil flame with a halo, always turned to the eye.

uniform float offset = 0.0;

void vertex() {
	vec3 middle = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(middle + vec3(VERTEX.xy, 0.03), 1.0);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.62)) * vec2(1.0, -1.0);
	float now = TIME + offset;
	p.x += sin(now * 7.0 + p.y * 9.0) * 0.012 * smoothstep(0.0, 0.4, p.y);
	float beat = 0.94 + 0.06 * sin(now * 11.0) * sin(now * 3.7);
	float wide = 0.085 * sqrt(max(0.0, 1.0 - pow((p.y - 0.06) / 0.27, 2.0))) * (1.0 - smoothstep(0.05, 0.36, p.y) * 0.75);
	float core = 1.0 - smoothstep(wide * 0.5, wide + 0.02, abs(p.x));
	float halo = pow(max(0.0, 1.0 - length(p * vec2(1.0, 0.9)) * 2.0), 2.4);
	vec3 color = mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.86, 0.55), core);
	ALBEDO = color * (core * 2.6 + halo * 0.55) * beat;
	ALPHA = 1.0;
}
