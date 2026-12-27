shader_type canvas_item;
// Colored glass between three mirrors, seen down a dark tube.
uniform float turn = 0.0;
uniform float shape = 1.78;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(shape, 1.0) * 2.3;
	float r = length(p);
	vec2 q = p;
	float slice = 3.14159265 / 6.0;
	float a = atan(q.y, q.x) + turn * 0.15;
	a = abs(mod(a, slice * 2.0) - slice);
	q = vec2(cos(a), sin(a)) * r;
	q = q * 3.2 + vec2(turn * 1.3, sin(turn * 0.8) * 1.7);
	vec2 cell = floor(q);
	float best = 9.0;
	float second = 9.0;
	vec2 id = cell;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = floor(cell + vec2(float(i), float(j)) + 0.5);
			vec2 h = hash(c);
			vec2 at = c + 0.5 + 0.38 * sin(turn * (1.5 + h.x * 2.0) + 6.28 * h);
			float d = length(at - q);
			if (d < best) { second = best; best = d; id = c; }
			else if (d < second) { second = d; }
		}
	}
	vec2 h = hash(id + 3.7);
	vec3 glass = mix(vec3(0.55, 0.05, 0.09), vec3(0.08, 0.2, 0.42), step(0.25, h.x));
	glass = mix(glass, vec3(0.08, 0.32, 0.2), step(0.5, h.x));
	glass = mix(glass, vec3(0.82, 0.52, 0.12), step(0.72, h.x));
	glass = mix(glass, vec3(0.4, 0.14, 0.4), step(0.9, h.x));
	float lead = smoothstep(0.02, 0.09, second - best);
	vec3 color = glass * (0.5 + 1.1 * (1.0 - best)) * lead;
	color *= smoothstep(1.05, 0.98, r);
	COLOR = vec4(color, 1.0);
}
