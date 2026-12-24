shader_type spatial;
// The woven bed of the trampoline. `dent` is where it is pushed down, and how far.
render_mode cull_disabled;

uniform vec3 dent = vec3(0.0);
uniform vec2 half_size = vec2(1.7, 1.0);

varying vec2 spot;

float sink(vec2 p) {
	vec2 at = p / half_size;
	float edge = (1.0 - at.x * at.x) * (1.0 - at.y * at.y);
	float near = exp(-dot(p - dent.xy, p - dent.xy) * 5.0);
	return dent.z * edge * mix(0.45, 1.25, near);
}

void vertex() {
	spot = VERTEX.xz;
	float here = sink(spot);
	VERTEX.y -= here;
	NORMAL = normalize(vec3(sink(spot + vec2(0.02, 0.0)) - here, 0.02, sink(spot + vec2(0.0, 0.02)) - here));
}

float line(float d, float wide) {
	float soft = max(fwidth(d), 0.0005);
	return 1.0 - smoothstep(wide - soft, wide + soft, abs(d));
}

void fragment() {
	// Crossed straps, one over and one under.
	vec2 cell = spot / 0.05;
	float over = mod(floor(cell.x) + floor(cell.y), 2.0);
	vec2 in_cell = fract(cell) - 0.5;
	float round_strap = mix(in_cell.x * in_cell.x, in_cell.y * in_cell.y, over) * 4.0;
	float far = smoothstep(0.2, 0.9, fwidth(cell.x) + fwidth(cell.y));
	vec3 weave = mix(vec3(0.62, 0.66, 0.7), vec3(0.42, 0.46, 0.52), round_strap * (1.0 - far) + 0.5 * far);
	vec3 red = vec3(0.77, 0.095, 0.027);
	float cross_mark = max(line(spot.x, 0.025) * step(abs(spot.y), 0.35), line(spot.y, 0.025) * step(abs(spot.x), 0.35));
	vec2 box = abs(spot) - vec2(1.0, 0.54);
	float outline = line(max(box.x, box.y), 0.025);
	ALBEDO = mix(weave, red, max(cross_mark, outline));
	ROUGHNESS = 0.85;
}
