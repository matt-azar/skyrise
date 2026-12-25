shader_type spatial;
// Chart paper that runs out from under four pens. `traces` holds the last samples of
// each pen in a ring, and `head` counts samples, so the paper glides between them.

uniform sampler2D traces : filter_nearest;
uniform float head = 0.0;
uniform vec2 paper = vec2(0.3, 0.29); // Meters across and along.

const float SAMPLES = 240.0;
const float SHOWN = 200.0;

float pen(float index, float row) {
	return texelFetch(traces, ivec2(int(mod(index, SAMPLES)), int(row)), 0).r;
}

void fragment() {
	vec3 color = vec3(0.90, 0.87, 0.77);
	float along = head - UV.y * SHOWN;
	// Printed rules: fine ones every half second, heavier ones across every five.
	vec2 meters = UV * paper;
	float drift = along / SHOWN * paper.y;
	vec2 fine = abs(fract(vec2(meters.x, drift) / 0.0075) - 0.5) * 0.0075;
	vec2 wide = abs(fract(vec2(meters.x, drift) / 0.0375) - 0.5) * 0.0375;
	vec2 soft = vec2(fwidth(meters.x), fwidth(meters.y)) + 0.00001;
	vec2 fine_line = 1.0 - smoothstep(vec2(0.0), soft, 0.00375 - fine);
	vec2 wide_line = 1.0 - smoothstep(vec2(0.0), soft * 1.3, 0.01875 - wide);
	color = mix(color, vec3(0.50, 0.66, 0.58), max(max(fine_line.x, fine_line.y) * 0.3, max(wide_line.x, wide_line.y) * 0.55));
	float row = clamp(floor(UV.x * 4.0), 0.0, 3.0);
	float lane = paper.x / 8.0;
	float here = (fract(UV.x * 4.0) * 2.0 - 1.0) * lane;
	if (along > 1.0) {
		float whole = floor(along);
		float from = pen(whole, row);
		float to = pen(whole + 1.0, row);
		float step_long = paper.y / SHOWN;
		float slope = (to - from) * lane / step_long;
		float away = abs(here - mix(from, to, along - whole) * lane) / sqrt(1.0 + slope * slope);
		float width = max(0.0006, soft.x * 0.7);
		vec3 ink = row > 2.5 ? vec3(0.55, 0.12, 0.10) : vec3(0.10, 0.14, 0.36);
		color = mix(color, ink, 1.0 - smoothstep(width * 0.6, width * 1.6, away));
	}
	ALBEDO = color;
	EMISSION = color * 0.08;
	ROUGHNESS = 0.85;
}
