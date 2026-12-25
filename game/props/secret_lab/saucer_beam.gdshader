shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// The column of light. Only its far side is drawn, so there is never more than one sheet.

uniform float long = 50.0;
uniform float spread = 0.13;
uniform float strength = 1.0;

varying float down;

void vertex() {
	down = 0.5 - VERTEX.y;
	VERTEX.xz *= 2.0 * (0.8 + down * long * spread);
}

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float fall = mix(1.0, 0.25, sqrt(down)) * smoothstep(1.0, 0.96, down);
	float bands = 0.88 + 0.12 * sin(down * long * 0.9 - TIME * 5.0);
	ALBEDO = vec3(0.60, 0.50, 1.0) * edge * fall * bands * strength * 0.30;
}
