shader_type spatial;
// The bow in the spray when he rises on the third day.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float bright = 0.0;

void fragment() {
	float r = UV.y;
	vec3 c = clamp(vec3(1.7 - 3.4 * abs(r - 0.86), 1.35 - 3.6 * abs(r - 0.55), 1.4 - 3.6 * abs(r - 0.24)), 0.0, 1.0);
	float edge = smoothstep(0.0, 0.25, r) * smoothstep(1.0, 0.78, r) * smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = c * edge * bright * 0.30;
}
