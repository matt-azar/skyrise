shader_type spatial;
render_mode cull_disabled;
// The wooden people on the field and what they dropped. tools/rome/field_fallen.py says what
// the points hold: COLOR.r how open, COLOR.g of what (in tenths), COLOR.b how dirty.

instance uniform float side = 1.0; // 0 for Brutus's army, 1 for Caesar's.
instance uniform float dice = 0.5; // What makes one of them differ from another.

varying flat float kind;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void vertex() {
	kind = floor(clamp(COLOR.g, 0.0, 1.0) * 10.0 + 0.5);
}

void fragment() {
	vec2 at = UV + vec2(floor(dice * 40.0) * 0.7, dice * 9.0);
	float width = max(fwidth(UV.x), fwidth(UV.y)); // Patterns finer than a dot are left out.
	float close = 1.0 - smoothstep(0.0015, 0.006, width);
	float spots = grain(at * 9.0);
	float dirt = clamp(COLOR.b * 0.8 + (spots - 0.5) * 0.7, 0.0, 1.0);
	vec3 paint;
	float rough = 0.9, metal = 0.0, gloss = 0.3;
	if (kind < 1.5) { // Limewood, painted on the limbs and bare at the joints.
		float line = grain(vec2(at.x * 190.0, at.y * 9.0)) * 0.6 + grain(vec2(at.x * 70.0, at.y * 4.0)) * 0.4;
		vec3 wood = mix(vec3(0.17, 0.085, 0.035), vec3(0.36, 0.21, 0.1), mix(0.5, line, close));
		rough = 0.6;
		if (kind < 0.5) {
			// Rubbed through in a few places, the more where it is worn, with ragged edges.
			float worn = grain(at * vec2(34.0, 13.0)) * 0.6 + grain(at * vec2(97.0, 41.0)) * 0.27 + grain(at * 230.0) * 0.13 + 0.06 * dice;
			float chip = smoothstep(0.775, 0.80, worn);
			float rim = smoothstep(0.745, 0.765, worn);
			vec3 coat = mix(vec3(0.43, 0.28, 0.17), vec3(0.54, 0.38, 0.25), dice) * mix(0.9, 1.06, spots);
			coat *= 1.0 - 0.1 * close * smoothstep(0.55, 0.8, line); // The grain shows through the paint.
			coat = mix(coat, vec3(0.58, 0.5, 0.41), rim);
			paint = mix(coat, wood, chip);
			rough = mix(0.5, 0.85, chip);
		} else {
			paint = wood;
		}
		dirt *= 0.55;
	} else if (kind < 2.5 || kind > 7.5 && kind < 8.5 || kind > 5.5 && kind < 6.5) { // Wool, linen and a crest's hair
		float mine = kind > 5.5 && kind < 6.5 ? 0.0 : side;
		vec3 red = mix(vec3(0.2, 0.014, 0.014), vec3(0.31, 0.045, 0.03), dice), pale = mix(vec3(0.36, 0.3, 0.2), vec3(0.5, 0.45, 0.34), dice);
		paint = mix(pale, red, mine);
		float thread = grain(at * vec2(420.0, 60.0)) + grain(at * vec2(60.0, 420.0)) - 1.0;
		paint *= 1.0 + 0.35 * thread * close + 0.25 * (grain(at * 27.0) - 0.5);
		gloss = 0.15;
	} else if (kind < 3.5) { // Leather
		paint = mix(vec3(0.06, 0.028, 0.014), vec3(0.13, 0.065, 0.03), grain(at * 31.0));
		rough = 0.62;
	} else if (kind < 4.5) { // Bronze, dull with weather
		paint = mix(vec3(0.46, 0.27, 0.09), vec3(0.25, 0.17, 0.075), smoothstep(0.35, 0.8, grain(at * 14.0) * 0.6 + grain(at * 47.0) * 0.4));
		rough = 0.45;
		metal = 0.4;
	} else if (kind < 5.5) {
		paint = mix(vec3(0.3, 0.3, 0.31), vec3(0.13, 0.08, 0.05), smoothstep(0.5, 0.85, grain(at * 33.0)));
		rough = 0.42;
		metal = 0.45;
	} else if (kind < 7.5) {
		paint = vec3(0.012, 0.009, 0.007);
	} else if (kind < 9.5) { // Mail: rows of rings, each half a ring along from the last.
		vec2 cell = UV * vec2(110.0, 130.0);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		float ring = abs(length(fract(cell) - 0.5) - 0.33);
		float shine = 1.0 - smoothstep(0.06, 0.2, ring);
		paint = vec3(0.2, 0.19, 0.175) * mix(0.62, mix(0.2, 1.15, shine), 1.0 - smoothstep(0.0012, 0.004, width));
		rough = 0.55;
		metal = 0.2; // More would mirror the blue of the sky.
	} else { // Strips of leather, each with a stud near its end
		float across = fract(UV.x / 0.05), gap = smoothstep(0.03, 0.09, across) * smoothstep(0.03, 0.09, 1.0 - across);
		paint = mix(vec3(0.075, 0.036, 0.017), vec3(0.15, 0.078, 0.036), grain(vec2(floor(UV.x / 0.05) * 3.7, dice * 7.0)));
		paint *= mix(0.12, 1.0, gap);
		rough = 0.6;
	}
	paint = mix(paint, vec3(0.13, 0.09, 0.055), dirt * 0.55);
	float open = clamp(COLOR.r, 0.0, 1.0);
	ALBEDO = paint * mix(0.3, 1.0, open);
	ROUGHNESS = clamp(rough + dirt * 0.3, 0.3, 1.0);
	METALLIC = metal * (1.0 - dirt * 0.6);
	SPECULAR = gloss;
	AO = open;
	AO_LIGHT_AFFECT = 0.35;
}
