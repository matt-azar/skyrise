shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The glass floor of the upper stacks, seen from below: round lenses in an iron
// grid, with some of the light upstairs in them.

uniform vec3 glass : source_color = vec3(0.42, 0.62, 0.62);
uniform vec3 iron : source_color = vec3(0.035, 0.05, 0.046);
uniform float glow = 0.68;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float dice(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = at.xz;
	vec2 cell = floor(p / 0.1);
	vec2 in_cell = fract(p / 0.1) - 0.5;
	float fine = clamp(1.6 - max(fwidth(p.x), fwidth(p.y)) / 0.035, 0.0, 1.0);
	float r = length(in_cell) / 0.42;
	float lens = 1.0 - smoothstep(0.93, 1.05, r);
	float bright = (0.45 + 0.75 * smoothstep(0.95, 0.1, r)) * (0.72 + 0.4 * dice(cell));
	// Big iron frames, every 1.2 m
	vec2 frame = abs(fract(p / vec2(1.2, 0.86)) - 0.5) * vec2(1.2, 0.86);
	float bar = max(step(0.6 - 0.028, frame.x), step(0.43 - 0.024, frame.y));
	float drift = 0.72 + 0.28 * sin(p.x * 0.9 + 1.3) * sin(p.y * 0.7);
	vec3 near = mix(iron, glass * bright * glow, lens);
	vec3 color = mix(glass * glow * 0.44, near, fine) * drift;
	color = mix(color, iron, bar);
	ALBEDO = color;
}
