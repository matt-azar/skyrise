shader_type spatial;
render_mode unshaded;
// A round green tube with one of four traces.

uniform float on = 1.0;
uniform int line = 0;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float trace(float x) {
	if (line == 0) {
		return 0.26 * sin((x + TIME * 0.12) * 18.0);
	}
	if (line == 1) {
		float tooth = fract(x * 5.0 + TIME * 0.4);
		return 0.42 * tooth - 0.2 - (tooth < 0.12 ? 0.16 : 0.0);
	}
	if (line == 2) {
		float n = floor(x * 26.0 + floor(TIME * 6.0) * 3.0);
		return hash(n) > 0.72 ? 0.3 : -0.12;
	}
	float beat = fract(x * 0.9 - TIME * 0.22);
	return 0.34 * exp(-pow((beat - 0.3) * 13.0, 2.0)) - 0.16 * exp(-pow((beat - 0.42) * 16.0, 2.0)) - 0.04;
}

void fragment() {
	vec2 p = UV - 0.5;
	float inside = smoothstep(0.5, 0.485, length(p));
	vec2 grid = abs(fract(UV * 8.0) - 0.5);
	float lines = smoothstep(0.47, 0.5, max(grid.x, grid.y)) * 0.25;
	float slope = (trace(p.x + 0.01) - trace(p.x - 0.01)) / 0.02;
	float away = abs(-p.y - trace(p.x)) / sqrt(1.0 + slope * slope);
	float glow = (smoothstep(0.014, 0.004, away) * 2.2 + exp(-away * 40.0) * 0.4) * on;
	vec3 seen = vec3(0.012, 0.04, 0.026) + vec3(0.05, 0.14, 0.09) * lines + vec3(0.3, 1.0, 0.5) * glow;
	ALBEDO = seen * inside;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = inside;
}
