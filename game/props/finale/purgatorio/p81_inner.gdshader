shader_type spatial;
// Somebody inside a stone, whom only shut eyes see.
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, cull_back;

uniform float shut = 0.0;

varying float open;
varying vec3 at;

void vertex() {
	open = COLOR.r;
	at = VERTEX;
}

void fragment() {
	float far = length(VERTEX);
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	float runs = 0.5 + 0.5 * sin(at.y * 9.0 - TIME * 1.4 + sin(at.x * 11.0));
	ALBEDO = mix(vec3(0.75, 0.24, 0.08), vec3(1.0, 0.80, 0.50), edge) * (0.10 + edge * 1.25 * (0.7 + 0.5 * runs)) * open * exp(-far * 0.07) * 1.5;
	ALPHA = shut;
}
