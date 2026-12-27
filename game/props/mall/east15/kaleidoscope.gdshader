shader_type spatial;
render_mode unshaded;
// Six-fold mirrors over a drift of colored glass.
uniform float turn = 0.0;
uniform float slip = 0.0;

vec2 scatter(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

vec3 glass(float pick) {
	vec3 tints[6] = vec3[](vec3(0.85, 0.15, 0.2), vec3(0.95, 0.65, 0.1), vec3(0.1, 0.6, 0.55), vec3(0.2, 0.3, 0.8), vec3(0.9, 0.35, 0.65), vec3(0.95, 0.9, 0.75));
	return tints[int(pick * 5.99)];
}

void fragment() {
	vec2 at = (UV - 0.5) * 5.0; // The rest of the pane is the dark of the tube.
	float out_from = length(at);
	float wedge = PI / 6.0;
	float angle = atan(at.y, at.x) + turn * 0.25;
	angle = abs(mod(angle, 2.0 * wedge) - wedge);
	vec2 p = vec2(cos(angle), sin(angle)) * out_from;
	float c = cos(turn), s = sin(turn);
	p = mat2(vec2(c, s), vec2(-s, c)) * (p + vec2(0.7, 0.35)) * 6.5;
	vec2 cell = floor(p);
	float first = 9.0, second = 9.0;
	vec2 owner = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 there = floor(cell + vec2(float(x), float(y)) + 0.5);
			vec2 r = scatter(there);
			vec2 spot = there + 0.5 + 0.42 * sin(slip * (0.6 + r) + r * TAU);
			float away = length(spot - p);
			if (away < first) { second = first; first = away; owner = there; }
			else if (away < second) { second = away; }
		}
	}
	float edge = smoothstep(0.02, 0.09, second - first);
	vec3 color = glass(scatter(owner + 7.0).x) * (0.55 + 0.75 * (1.0 - first)) * mix(0.15, 1.0, edge);
	color += vec3(1.0, 0.95, 0.85) * pow(max(1.0 - first * 1.6, 0.0), 6.0) * 0.6;
	ALBEDO = color * smoothstep(1.0, 0.93, out_from);
}
