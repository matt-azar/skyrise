shader_type spatial;
// Rows of little lamps on the computer, a few of which are always changing their minds.

uniform vec2 count = vec2(16.0, 6.0);
uniform float busy = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 cell = floor(UV * count);
	vec2 in_cell = fract(UV * count) - 0.5;
	float round_it = 1.0 - smoothstep(0.24, 0.31, length(in_cell * vec2(1.0, 1.0)));
	float rate = mix(0.25 + hash(cell) * 0.9, 9.0, busy);
	float on = step(0.62, hash(cell + floor(TIME * rate + hash(cell.yx) * 9.0)));
	vec3 lamp = mix(vec3(0.20, 0.13, 0.07), vec3(1.0, 0.72, 0.30), on);
	ALBEDO = mix(vec3(0.075, 0.09, 0.085), lamp * 0.5, round_it);
	EMISSION = lamp * round_it * on * 1.6;
	ROUGHNESS = 0.45;
}
