shader_type spatial;
render_mode unshaded, shadows_disabled;
// The one program the makers ever received: a living room, two people and a
// plate, drawn as gray shapes and seen through far too much weather.

uniform float power = 0.0;
uniform float snow = 0.35;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float block(vec2 at, vec2 middle, vec2 half_size, float round_by) {
	vec2 d = abs(at - middle) - half_size + round_by;
	return 1.0 - smoothstep(-0.006, 0.006, length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - round_by);
}

float person(vec2 at, vec2 feet, float sitting, float walk) {
	at -= feet + vec2(0.0, abs(sin(walk)) * 0.012);
	float tall = mix(0.0, -0.13, sitting);
	float shape = block(at, vec2(0.0, 0.33 + tall), vec2(0.062, 0.1), 0.04);
	shape = max(shape, 1.0 - smoothstep(0.045, 0.054, length((at - vec2(0.0, 0.495 + tall)) * vec2(1.1, 0.9))));
	float swing = sin(walk) * 0.05 * (1.0 - sitting);
	shape = max(shape, block(at, vec2(swing * at.y * 0.0 + swing * 0.5, 0.12), vec2(0.026, 0.125 * (1.0 - sitting * 0.3)), 0.01));
	shape = max(shape, block(at, vec2(-swing * 0.5 + 0.09 * sitting, 0.12), vec2(0.026, 0.125 * (1.0 - sitting * 0.3)), 0.01));
	return max(shape, sitting * block(at, vec2(0.05, 0.2), vec2(0.07, 0.03), 0.02));
}

// `at` is 0 to 1 across, and up from the bottom.
float scene(vec2 at, float time) {
	float light = 0.42 + 0.14 * at.y;
	light = mix(light, 0.24, 1.0 - step(0.2, at.y));
	light = mix(light, 0.68, block(at, vec2(0.2, 0.66), vec2(0.1, 0.15), 0.0)); // A window with nothing in it.
	light = mix(light, 0.3, block(at, vec2(0.2, 0.66), vec2(0.004, 0.15), 0.0));
	light = mix(light, 0.14, block(at, vec2(0.87, 0.46), vec2(0.09, 0.3), 0.0)); // The door.
	light = mix(light, 0.85, block(at, vec2(0.52, 0.8), vec2(0.07, 0.035), 0.02)); // The lamp.
	light = mix(light, 0.13, block(at, vec2(0.46, 0.31), vec2(0.2, 0.09), 0.04)); // A sofa.
	float turn = mod(time, 36.0);
	// He comes in, sits, gets up and goes out. So it goes every time.
	float walk_in = smoothstep(2.0, 7.0, turn);
	float walk_out = smoothstep(26.0, 31.0, turn);
	float x = mix(1.1, 0.44, walk_in) + walk_out * 0.7;
	float sits = smoothstep(7.0, 8.0, turn) - smoothstep(25.0, 26.0, turn);
	float moving = step(2.0, turn) * step(turn, 7.0) + step(26.0, turn) * step(turn, 31.0);
	light = mix(light, 0.05, person(at, vec2(x, 0.17), sits, time * 7.0 * moving));
	// She brings the plate.
	float comes = smoothstep(11.0, 15.0, turn) - smoothstep(19.0, 23.0, turn);
	float her = mix(-0.15, 0.27, comes);
	light = mix(light, 0.75, person(at, vec2(her, 0.13), 0.0, time * 7.0 * step(0.01, comes) * step(comes, 0.99)));
	float plate_x = turn < 16.0 ? her + 0.09 : 0.36;
	light = mix(light, 0.97, block(at, vec2(plate_x, turn < 16.0 ? 0.44 : 0.25), vec2(0.045, 0.01), 0.008) * step(11.0, turn) * step(turn, 27.0));
	light = mix(light, 0.2, block(at, vec2(0.36, 0.16), vec2(0.09, 0.08), 0.01));
	return light;
}

void fragment() {
	vec2 from = UV * 2.0 - 1.0;
	from *= 1.0 + 0.09 * dot(from.yx, from.yx);
	float inside = smoothstep(1.0, 0.92, length(max(abs(from) - vec2(0.84, 0.8), vec2(0.0))) / 0.16);
	inside *= step(abs(from.y), clamp(power * 3.0 - 0.6, 0.01, 1.0)) * step(abs(from.x), clamp(power * 6.0, 0.0, 1.0));
	vec2 at = vec2(from.x, -from.y) * 0.5 + 0.5;
	float tick = floor(TIME * 24.0);
	at.x += (hash(vec2(floor(at.y * 90.0), tick)) - 0.5) * 0.035 * snow;
	at.x += sin(at.y * 9.0 + TIME * 2.0) * 0.02 * snow;
	float slip = snow > 0.5 ? fract(TIME * 0.09) : 0.0; // The picture will not hold.
	at.y = fract(at.y + slip);
	float light = scene(at, TIME);
	light = mix(light, scene(at - vec2(0.04, 0.0), TIME), 0.4); // A ghost beside everything.
	float speck = hash(floor(at * vec2(190.0, 140.0)) + tick * 0.37);
	light = mix(light, speck, 0.04 + snow * 0.75);
	light *= 0.8 + 0.2 * sin(from.y * 330.0);
	light *= 0.9 + 0.2 * smoothstep(0.15, 0.0, abs(fract(at.y - TIME * 0.13) - 0.5));
	vec3 glass = vec3(0.02, 0.026, 0.028);
	ALBEDO = mix(glass, light * vec3(0.82, 0.96, 1.08) * 1.1, inside * step(0.02, power));
}
