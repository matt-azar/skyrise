shader_type spatial;
// Everything the grill cooks, in one material. COLOR is the paint and its alpha the roughness.
// UV.x says what it is, UV.y how much of a detail it has. UV2.x is how done it is, or, on the
// griddle, which side it belongs to: 0 below, 1 above, and `done` holds both sides.
instance uniform vec2 done = vec2(-1.0, -1.0);
instance uniform float hot = 0.0; // Fat bubbles while it fries

varying vec3 spot;
varying flat int kind;

float chance(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }

float cloud(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(chance(i), chance(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(chance(floor(i + vec3(0, 1, 0) + 0.5)), chance(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(chance(floor(i + vec3(0, 0, 1) + 0.5)), chance(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(chance(floor(i + vec3(0, 1, 1) + 0.5)), chance(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

// Through four colors at 0, 0.6, 1.1 and 2 of doneness, and nearly black at 3.
vec3 browned(float d, vec3 raw, vec3 pale, vec3 good, vec3 dark) {
	vec3 c = mix(raw, pale, smoothstep(0.0, 0.6, d));
	c = mix(c, good, smoothstep(0.5, 1.1, d));
	c = mix(c, dark, smoothstep(1.3, 2.1, d));
	return mix(c, vec3(0.012, 0.009, 0.008), smoothstep(2.1, 2.9, d));
}

void vertex() {
	spot = VERTEX;
	kind = int(UV.x + 0.5);
}

void fragment() {
	float some = UV.y;
	float d = done.x < 0.0 ? UV2.x : mix(done.y, done.x, UV2.x);
	float other = done.x < 0.0 ? 1.0 : mix(done.x, done.y, UV2.x);
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	float rough = COLOR.a, shine = 0.5, bump = 0.0;
	vec3 grain = spot * 260.0;
	float fine = cloud(grain), broad = cloud(spot * 75.0 + 3.0);
	float patchy = d + (broad - 0.5) * 0.7 * smoothstep(0.2, 0.9, d);
	if (kind == 0) { // Paint, a little mottled
		paint *= 1.0 + (fine * 0.6 + broad * 0.4 - 0.5) * some;
	} else if (kind == 1) { // Ground beef
		float lumps = cloud(spot * 190.0) * 0.65 + cloud(spot * 420.0) * 0.35;
		vec3 raw = mix(vec3(0.42, 0.055, 0.045), vec3(0.62, 0.2, 0.16), smoothstep(0.6, 0.85, lumps));
		vec3 pale = vec3(0.22, 0.11, 0.075), good = vec3(0.1, 0.036, 0.016), dark = vec3(0.03, 0.014, 0.009);
		paint = browned(patchy, raw, pale, good, dark) * mix(0.55, 1.35, lumps);
		rough = mix(0.5, 0.42, clamp(d, 0.0, 1.0)) + smoothstep(1.8, 2.6, d) * 0.4;
		bump = lumps * 1.6;
	} else if (kind == 2) { // Egg white, to its lace at the rim
		vec3 raw = vec3(0.62, 0.55, 0.36), set = vec3(0.86, 0.84, 0.78);
		float edge = smoothstep(0.72, 1.0, some + (broad - 0.5) * 0.3);
		paint = mix(raw, set, smoothstep(0.1, 0.75, d));
		float crisp = clamp((d - 0.8) * 1.1, 0.0, 1.0) * edge + smoothstep(1.4, 2.4, patchy);
		paint = mix(paint, vec3(0.34, 0.14, 0.03), clamp(crisp, 0.0, 1.0));
		paint = mix(paint, vec3(0.02, 0.012, 0.008), smoothstep(2.1, 2.9, patchy));
		rough = mix(0.12, 0.42, smoothstep(0.1, 0.9, d));
		bump = broad * 1.2 + fine * 0.3;
	} else if (kind == 3) { // Yolk
		paint = mix(vec3(0.86, 0.33, 0.012), vec3(0.84, 0.52, 0.12), smoothstep(0.9, 1.9, d));
		paint = mix(paint, vec3(0.1, 0.05, 0.02), smoothstep(2.2, 3.0, d));
		rough = mix(0.1, 0.5, smoothstep(0.8, 1.8, d));
	} else if (kind == 4) { // Crumb of bread
		float holes = smoothstep(0.62, 0.8, cloud(spot * 330.0) * 0.6 + fine * 0.4);
		paint = browned(patchy, vec3(0.83, 0.72, 0.5), vec3(0.8, 0.58, 0.28), vec3(0.5, 0.22, 0.055), vec3(0.09, 0.036, 0.014)) * (1.0 - holes * 0.28);
		rough = 0.85;
		bump = -holes;
	} else if (kind == 5) { // Batter: bubbles above while the other side cooks, then brown with a pale rim
		float edge = smoothstep(0.8, 0.97, some);
		float wet = 1.0 - smoothstep(0.0, 0.5, d);
		vec3 good = mix(vec3(0.42, 0.17, 0.04), vec3(0.62, 0.34, 0.1), smoothstep(0.35, 0.7, broad));
		paint = browned(d * (1.0 - edge * 0.75), vec3(0.83, 0.67, 0.4), vec3(0.78, 0.5, 0.2), good, vec3(0.09, 0.035, 0.015));
		vec2 cell = floor(spot.xz * 150.0), in_cell = fract(spot.xz * 150.0) - 0.5;
		float born = chance(vec3(cell, 4.0));
		float ring = length(in_cell + (vec2(chance(vec3(cell, 1.0)), chance(vec3(cell, 2.0))) - 0.5) * 0.4);
		float hole = wet * step(born, smoothstep(0.35, 1.0, other) * 0.6) * (1.0 - smoothstep(0.1, 0.24, ring));
		paint *= 1.0 - hole * 0.45;
		rough = mix(0.62, 0.25, wet * (1.0 - smoothstep(0.4, 1.0, other)));
		bump = -hole * 2.0 + broad * 0.3;
	} else if (kind == 6) { // Frankfurter
		float marks = smoothstep(0.62, 0.75, cloud(spot * vec3(60.0, 160.0, 160.0)));
		paint = browned(d * 0.8 + marks * smoothstep(0.4, 1.2, d) * 0.9, vec3(0.5, 0.15, 0.08), vec3(0.4, 0.085, 0.035), vec3(0.27, 0.045, 0.018), vec3(0.05, 0.018, 0.01));
		rough = 0.28 + smoothstep(1.6, 2.4, d) * 0.4;
	} else if (kind == 7) { // Onion
		paint = browned(patchy, vec3(0.82, 0.8, 0.7), vec3(0.74, 0.58, 0.3), vec3(0.42, 0.18, 0.04), vec3(0.07, 0.03, 0.013));
		paint *= 0.88 + 0.24 * fine;
		rough = mix(0.3, 0.5, clamp(d, 0.0, 1.0));
	} else if (kind == 8) { // Fried in the fryer, darker at the ends
		paint = browned(patchy * (0.9 + some * 0.35), vec3(0.8, 0.69, 0.4), vec3(0.79, 0.52, 0.16), vec3(0.6, 0.29, 0.05), vec3(0.13, 0.05, 0.015)) * paint;
		rough = 0.5;
		bump = fine * 0.8;
	} else if (kind == 9) { // A basket of plastic, woven
		vec2 net = fract(vec2(atan(spot.x, spot.z) * 9.0, spot.y * 72.0));
		if (some > 0.5 && net.x > 0.24 && net.y > 0.34) { discard; }
	} else if (kind == 10) { // Red gingham on waxed paper
		vec2 band = step(0.5, fract(spot.xz * 62.0));
		paint = mix(paint, vec3(0.62, 0.05, 0.035), (band.x + band.y) * 0.45);
	}
	if (hot > 0.0 && kind < 9) { // Fat spitting round whatever fries
		float spit = chance(vec3(floor(spot.xz * 210.0), floor(TIME * 9.0)));
		shine += step(0.93, spit) * hot * 0.4;
		rough = mix(rough, 0.12, step(0.9, spit) * hot * (1.0 - UV2.x) * 0.8);
	}
	if (bump != 0.0) {
		vec3 along = dFdx(VERTEX), up = dFdy(VERTEX);
		float size = 0.00055;
		vec3 a = cross(up, NORMAL), b = cross(NORMAL, along);
		float area = dot(along, a);
		vec3 lean = sign(area) * (dFdx(bump) * a + dFdy(bump) * b) * size;
		NORMAL = normalize(max(abs(area), 1e-9) * NORMAL - lean);
	}
	ALBEDO = paint;
	ROUGHNESS = rough;
	SPECULAR = shine;
}
