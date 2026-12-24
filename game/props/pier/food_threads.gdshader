shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Threads flying from the spinning head out to the bowl.
uniform vec3 color : source_color = vec3(0.95, 0.6, 0.7);
uniform float amount = 0.0;
varying vec3 spot;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

void vertex() {
	float angle = UV.x * TAU;
	float far = mix(0.055, 0.285, UV.y);
	VERTEX = vec3(sin(angle) * far, 0.1 + 0.025 * sin(UV.y * PI) - INSTANCE_CUSTOM.x * 0.03, cos(angle) * far);
	spot = vec3(UV.x, UV.y, INSTANCE_CUSTOM.x);
}

void fragment() {
	float turn = spot.x + spot.y * 0.16 - TIME * (1.7 + spot.z * 0.6) + spot.z * 0.37;
	float n = fract(turn) * 90.0;
	float thread = chance(vec2(floor(n), floor(TIME * 9.0) + spot.z * 7.0));
	float line = smoothstep(0.5, 0.1, abs(fract(n) - 0.5)) * step(0.62, thread);
	ALBEDO = mix(color, vec3(1.0), 0.45) * 0.75;
	ALPHA = amount * line * (0.55 - spot.y * 0.25);
}
