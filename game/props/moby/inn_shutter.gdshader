shader_type spatial;
render_mode unshaded;
// Dusk and snow past a small old window with bad glass.

float hash(vec2 at) {
	at = round(at * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	at = fract(at * vec2(123.34, 456.21));
	at += dot(at, at + 45.32);
	return fract(at.x * at.y);
}

void fragment() {
	vec2 at = UV + vec2(sin(UV.y * 17.0) * 0.006, sin(UV.x * 23.0) * 0.004);
	vec3 color = mix(vec3(0.42, 0.55, 0.72), vec3(0.16, 0.22, 0.33), smoothstep(0.1, 1.0, at.y));
	color = mix(color, vec3(0.05, 0.06, 0.08), step(0.62 + 0.10 * step(0.5, fract(at.x * 1.6 + 0.2)) - 0.12 * step(0.86, fract(at.x * 1.6)), at.y)); // Roofs over the way
	for (int i = 0; i < 3; i++) {
		float size = 9.0 + float(i) * 6.0;
		vec2 grid = at * size + vec2(sin(TIME * 0.4 + float(i)) * 0.5 + TIME * 0.35, -TIME * (1.1 + 0.4 * float(i)));
		vec2 cell = floor(grid);
		vec2 off = fract(grid) - vec2(0.2 + 0.6 * hash(cell), 0.2 + 0.6 * hash(cell + 7.0));
		color += vec3(0.55, 0.6, 0.66) * smoothstep(0.16, 0.05, length(off)) * step(0.45, hash(cell + 3.0));
	}
	float frost = smoothstep(0.30, 0.05, min(min(at.x, 1.0 - at.x), min(at.y, 1.0 - at.y)) + 0.12 * hash(floor(at * 40.0)));
	ALBEDO = mix(color, vec3(0.62, 0.70, 0.78), frost * 0.6);
}
