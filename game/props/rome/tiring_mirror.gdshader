shader_type spatial;
// Polished tin. It gives back warm smears for the candles and, for whoever stands before
// it, a shape in the color of what they have on. It is too dull for a face.
uniform vec2 who = vec2(9.0, 0.0); // Where they stand, across, in halves of the mirror's width.
uniform float near = 0.0;
uniform vec3 cloak : source_color = vec3(0.2);
uniform vec3 hat : source_color = vec3(0.1);
uniform float hat_size = 0.0;
uniform float sway = 0.0;

float dent(vec2 p) {
	return sin(p.x * 7.0 + sin(p.y * 5.0) * 1.4) * 0.5 + sin(p.y * 9.0 + p.x * 3.0) * 0.5;
}

float blot(vec2 p, vec2 at, vec2 size, float soft) {
	return smoothstep(1.0 + soft, 1.0 - soft, length((p - at) / size));
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * 2.0, (1.0 - UV.y) * 2.0); // Half widths, from the foot up.
	float bump = dent(at);
	at += vec2(bump * 0.035, sin(at.x * 5.0 + at.y * 3.0) * 0.03);
	vec3 tin = mix(vec3(0.1, 0.095, 0.085), vec3(0.24, 0.215, 0.18), 0.5 + 0.35 * bump);
	tin += vec3(0.5, 0.27, 0.09) * (blot(at, vec2(-0.72, 1.45), vec2(0.12, 0.5), 0.9) + 0.7 * blot(at, vec2(0.76, 1.2), vec2(0.1, 0.44), 0.9)) * (0.9 + 0.1 * sin(TIME * 6.0));
	float x = who.x + sway;
	float head = blot(at, vec2(x, 1.5), vec2(0.2, 0.17), 0.55);
	float body = blot(at, vec2(x, 0.62), vec2(0.5, 0.86), 0.42);
	float shoulders = blot(at, vec2(x, 1.18), vec2(0.42, 0.2), 0.5);
	float brim = blot(at, vec2(x, 1.62 + 0.04 * hat_size), vec2(0.18 + 0.16 * hat_size, 0.08 + 0.06 * hat_size), 0.5) * step(0.01, hat_size);
	vec3 shape = mix(tin, vec3(0.2, 0.14, 0.1), head * near);
	shape = mix(shape, cloak * (0.6 + 0.25 * bump), max(body, shoulders) * near * 0.92);
	shape = mix(shape, hat * 0.7, brim * near);
	ALBEDO = shape;
	METALLIC = 0.35;
	ROUGHNESS = 0.42;
	EMISSION = shape * 0.35;
}
