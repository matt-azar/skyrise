shader_type spatial;
// The hand of light that brings back whoever falls.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled, cull_back;

uniform float strength = 0.0;

varying vec3 at;
varying float open;

void vertex() {
	at = VERTEX;
	open = COLOR.r;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.7);
	float drift = 0.5 + 0.5 * sin(at.y * 60.0 - TIME * 3.0 + sin(at.x * 50.0) * 2.0);
	float wrist = smoothstep(-0.34, -0.10, at.z); // It comes out of nothing.
	ALBEDO = mix(vec3(1.0, 0.74, 0.42), vec3(1.0, 0.96, 0.86), edge) * (0.16 + edge * 1.25 + 0.10 * drift) * mix(0.5, 1.1, open);
	ALPHA = strength * wrist;
}
