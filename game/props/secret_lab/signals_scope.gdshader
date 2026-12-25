shader_type spatial;
render_mode unshaded, shadows_disabled;
// A line on a cathode ray tube, or a pen's line on a strip of paper.

uniform vec2 shape = vec2(0.4, 0.3);
uniform float trace[96];
uniform vec3 beam : source_color = vec3(0.49, 1.0, 0.63);
uniform vec3 ground : source_color = vec3(0.03, 0.075, 0.05);
uniform bool paper = false;
uniform float slide = 0.0;     // How far the paper has moved, in grid squares
uniform float bracket = 0.0;   // Half the width that is let through, from 0 to 0.5
uniform float strength = 1.0;
uniform vec2 squares = vec2(10.0, 6.0);

float height(float x) {
	float at = clamp(x, 0.0, 1.0) * 95.0;
	int i = int(at);
	return mix(trace[i], trace[min(i + 1, 95)], fract(at));
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	float dot_size = 1.0 / 260.0;
	vec2 grid_at = at * squares + vec2(paper ? slide : 0.0, 0.0);
	vec2 line = abs(fract(grid_at + 0.5) - 0.5) / squares;
	line.x *= shape.x / shape.y;
	float soft = max(fwidth(at.y), 0.001);
	float grid = max(1.0 - smoothstep(0.0, 0.0025 + soft, line.x), 1.0 - smoothstep(0.0, 0.0025 + soft, line.y));
	float here = height(at.x);
	float before = height(at.x - dot_size);
	float after = height(at.x + dot_size);
	float low = min(here, min(before, after));
	float high = max(here, max(before, after));
	float away = max(max(low - at.y, at.y - high), 0.0);
	if (paper) {
		vec3 color = mix(vec3(0.93, 0.89, 0.78), vec3(0.72, 0.5, 0.5), grid * 0.55);
		float ink = 1.0 - smoothstep(0.004, 0.006 + soft * 1.5, away);
		ALBEDO = mix(color, vec3(0.13, 0.13, 0.3), ink) * 0.85;
	} else {
		float line_glow = 1.0 - smoothstep(0.004, 0.008 + soft, away);
		float halo = exp(-away * 26.0) * 0.28;
		vec3 color = ground + beam * grid * 0.1;
		if (bracket > 0.0) {
			float side = abs(at.x - 0.5);
			color += beam * 0.09 * (1.0 - step(bracket, side));
			color += vec3(1.0, 0.7, 0.28) * 0.8 * (1.0 - smoothstep(0.002, 0.004 + soft, abs(side - bracket)));
		}
		color += beam * (line_glow * 1.25 + halo) * strength;
		vec2 corner = abs(UV - 0.5) * 2.0;
		color *= 1.0 - 0.45 * pow(max(corner.x, corner.y), 5.0);
		ALBEDO = color;
	}
}
