shader_type canvas_item;
// Everything that lives on a slide, one square each. The square's color holds
// what it is (r, in sixteenths), how far out of focus (g), a phase (b) and
// whatever else that kind needs (a).
render_mode unshaded;

uniform float dark = 0.0; // 1 when the light comes from the side.

varying flat vec4 what;

float box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

float leaf(vec2 p, float r, float d) { // Two arcs that meet in points.
	p = abs(p);
	float b = sqrt(r * r - d * d);
	return (p.y - b) * d > p.x * b ? length(p - vec2(0.0, b)) : length(p - vec2(-d, 0.0)) - r;
}

float egg(vec2 p, vec2 r) {
	float k = length(p / r);
	return (k - 1.0) * min(r.x, r.y);
}

void vertex() {
	what = COLOR;
}

void fragment() {
	int kind = int(round(what.r * 16.0));
	float blur = what.g;
	float phase = what.b * 6.2832;
	float extra = what.a;
	vec2 p = (UV * 2.0 - 1.0) * (1.0 + blur * 0.5); // Room round the outline to be soft in.
	float soft = 0.018 + blur * 0.34;
	float d = 9.0; // Distance to the outline.
	float mark = 0.0; // Darker detail inside.
	vec3 tint = vec3(0.5, 0.4, 0.15);
	float body = 0.45; // How solid it is.
	vec3 shine = vec3(0.0);
	float t = TIME;
	if (kind == 0) { // Boat-shaped diatom.
		d = leaf(p.yx, 2.1, 1.92);
		mark = 0.6 * smoothstep(0.2, 0.9, sin(p.x * 78.0)) * step(0.02, abs(p.y)) + smoothstep(0.012, 0.0, abs(p.y));
		mark += smoothstep(0.05, 0.02, length(p));
		tint = vec3(0.62, 0.42, 0.1);
	} else if (kind == 1) { // Round diatom.
		float r = length(p);
		float a = atan(p.y, p.x);
		d = r - 0.78;
		mark = smoothstep(0.1, 0.9, sin(a * 40.0)) * smoothstep(0.35, 0.6, r) * 0.7;
		vec2 h = fract(p * 9.0 + vec2(0.0, 0.5 * floor(p.x * 9.0))) - 0.5;
		mark += smoothstep(0.42, 0.3, length(h)) * step(r, 0.42) * 0.55;
		mark += smoothstep(0.025, 0.0, abs(r - 0.6)) * 0.8;
		tint = vec3(0.5, 0.48, 0.16);
	} else if (kind == 2) { // Chain of cells with spines.
		float bend = p.y - 0.12 * sin(p.x * 3.0 + phase + t * 0.3);
		float cell = clamp(round(p.x / 0.3), -2.0, 2.0);
		vec2 q = vec2(p.x - cell * 0.3, bend);
		d = box(q, vec2(0.12, 0.13), 0.05);
		mark = smoothstep(0.06, 0.03, length(q)) * 0.9;
		float spine = min(line(q, vec2(-0.12, 0.12), vec2(-0.2, 0.62)), line(q, vec2(0.12, 0.12), vec2(0.2, 0.62)));
		spine = min(spine, min(line(q, vec2(-0.12, -0.12), vec2(-0.2, -0.62)), line(q, vec2(0.12, -0.12), vec2(0.2, -0.62))));
		d = min(d, spine - 0.006);
		tint = vec3(0.42, 0.5, 0.14);
	} else if (kind == 3) { // Copepod.
		float beat = sin(t * 9.0 + phase);
		d = egg(p - vec2(0.12, 0.0), vec2(0.36, 0.155));
		d = min(d, box(p - vec2(-0.36, 0.0), vec2(0.16, 0.05), 0.03));
		d = min(d, min(line(p, vec2(-0.5, 0.02), vec2(-0.72, 0.1)), line(p, vec2(-0.5, -0.02), vec2(-0.72, -0.1))) - 0.012);
		float sweep = 0.5 + extra * 0.4;
		float feelers = min(min(line(p, vec2(0.42, 0.06), vec2(0.3, sweep)), line(p, vec2(0.3, sweep), vec2(0.0, sweep + 0.22))),
				min(line(p, vec2(0.42, -0.06), vec2(0.3, -sweep)), line(p, vec2(0.3, -sweep), vec2(0.0, -sweep - 0.22))));
		d = min(d, feelers - 0.011);
		for (int i = 0; i < 4; i++) {
			float x = 0.25 - float(i) * 0.12;
			vec2 foot = vec2(x - 0.1 + beat * 0.03, 0.25);
			d = min(d, min(line(p, vec2(x, 0.1), foot), line(p, vec2(x, -0.1), vec2(foot.x, -foot.y))) - 0.007);
		}
		mark = smoothstep(0.012, 0.0, abs(fract(p.x * 7.0) - 0.5) / 7.0) * step(abs(p.y), 0.13) * step(-0.05, 0.4 - p.x) * 0.5;
		mark += smoothstep(0.09, 0.03, egg(p - vec2(0.02, 0.0), vec2(0.2, 0.05)) + 0.05) * 0.6;
		tint = vec3(0.62, 0.36, 0.2);
		shine = vec3(0.9, 0.05, 0.02) * smoothstep(0.035 + soft * 0.4, 0.0, length(p - vec2(0.41, 0.0)));
	} else if (kind == 4) { // Dinoflagellate with three horns. Flashes.
		d = egg(p, vec2(0.24, 0.2));
		d = min(d, line(p, vec2(0.0, 0.1), vec2(0.03, 0.85)) - mix(0.05, 0.012, clamp(p.y, 0.0, 1.0)));
		d = min(d, min(line(p, vec2(-0.15, -0.08), vec2(-0.42, 0.42)), line(p, vec2(0.15, -0.08), vec2(0.4, 0.36))) - 0.026);
		mark = smoothstep(0.025, 0.0, abs(p.y)) * 0.8;
		tint = vec3(0.6, 0.45, 0.2);
		shine = vec3(0.15, 0.65, 1.0) * extra * (exp(-3.2 * length(p)) * 1.6 + smoothstep(soft, 0.0, d) * 1.4);
	} else if (kind == 5) { // Radiolarian.
		float r = length(p);
		float a = atan(p.y, p.x);
		d = r - 0.42;
		float ray = abs(fract(a / 6.2832 * 14.0) - 0.5) / 14.0 * 6.2832 * r;
		ray = r > 0.4 ? 0.224 * r - ray : 9.0;
		d = min(d, max(ray - 0.012 * (1.1 - r), r - 0.92 + 0.12 * sin(a * 7.0 + phase)));
		vec2 h = fract(p * 8.0 + vec2(0.0, 0.5 * floor(p.x * 8.0))) - 0.5;
		mark = smoothstep(0.28, 0.4, length(h)) * step(r, 0.42) * 0.9;
		tint = vec3(0.5, 0.42, 0.42);
		body = 0.3;
	} else if (kind == 6) { // The algae that live in coral.
		float r = length(p);
		d = r - 0.7;
		mark = smoothstep(0.3, 0.2, length(p - vec2(0.2, 0.15))) * 0.8 + smoothstep(0.1, 0.0, abs(r - 0.62)) * 0.4;
		tint = vec3(0.45, 0.5, 0.08);
		body = 0.6;
	} else if (kind == 7) { // A speck of nothing much.
		float a = atan(p.y, p.x);
		d = length(p) - 0.4 - 0.14 * sin(a * 3.0 + phase) - 0.08 * sin(a * 7.0 + phase * 3.0);
		tint = vec3(0.3, 0.28, 0.25);
	} else if (kind == 8) { // Slipper-shaped ciliate.
		vec2 q = p;
		q.y += 0.08 * sin(p.x * 2.4 + 0.5);
		d = egg(q, vec2(0.74, 0.27 + 0.05 * p.x));
		float hair = sin((p.x * 1.0 - p.y * 0.2) * 95.0 + t * 14.0 * sign(p.y));
		d = min(d, max(d - 0.05, -hair * 0.02));
		float pulse = 0.05 + 0.035 * smoothstep(0.0, 1.0, abs(fract(t * 0.35 + extra) * 2.0 - 1.0));
		mark = smoothstep(0.02, 0.0, abs(length(q - vec2(-0.4, 0.0)) - pulse)) + smoothstep(0.02, 0.0, abs(length(q - vec2(0.4, 0.0)) - 0.12 + pulse));
		mark += smoothstep(0.14, 0.08, length((q - vec2(0.02, 0.03)) * vec2(0.8, 1.0))) * 0.6;
		tint = vec3(0.38, 0.45, 0.42);
		body = 0.35;
	} else if (kind == 9) { // Two lights, close together, going somewhere.
		float a = length(p - vec2(0.2, 0.14));
		float b = length(p - vec2(0.2, -0.14));
		float tail = length(p - vec2(-0.3, 0.12));
		float tail_b = length(p - vec2(-0.3, -0.12));
		float s = 0.05 + blur * 0.35;
		shine = vec3(1.0, 0.95, 0.8) * (exp(-a * a / (s * s)) + exp(-b * b / (s * s))) * (1.4 - blur);
		shine += vec3(1.0, 0.12, 0.05) * (exp(-tail * tail / (s * s)) + exp(-tail_b * tail_b / (s * s))) * 0.6 * (1.4 - blur);
	} else if (kind == 10) { // Coral larva, furred and pink.
		vec2 q = p;
		q.y *= 1.0 + 0.35 * p.x;
		d = egg(q, vec2(0.68, 0.38 + 0.03 * sin(t * 0.8 + phase)));
		d = min(d, max(d - 0.05, -sin(atan(p.y, p.x) * 60.0 + t * 10.0) * 0.02));
		mark = smoothstep(0.03, 0.0, abs(egg(q, vec2(0.5, 0.24)))) * 0.7;
		for (int i = 0; i < 6; i++) {
			vec2 at = vec2(sin(float(i) * 2.3) * 0.36, cos(float(i) * 1.7) * 0.15);
			mark += smoothstep(0.05, 0.02, length(q - at)) * 0.5;
		}
		tint = vec3(0.72, 0.3, 0.28);
	} else { // Not in any book. A thread with a row of lamps, and a gap in the row.
		float wave = 0.16 * sin(p.x * 4.0 - t * 0.9 + phase) * (0.4 + 0.6 * abs(p.x));
		d = max(abs(p.y - wave) - 0.02 * (1.0 - p.x * p.x), abs(p.x) - 0.96);
		float bead = p.x * 9.0;
		float n = round(bead);
		vec2 q = vec2((bead - n) / 9.0, p.y - wave);
		float on = step(abs(n), 8.0) * step(0.5, abs(n - 3.0)) * (0.5 + 0.5 * sin(n * 0.9 - t * 2.2));
		float s = 0.022 + blur * 0.05;
		shine = vec3(0.35, 1.0, 0.85) * exp(-dot(q, q) / (s * s)) * on * (1.3 - blur);
		tint = vec3(0.1, 0.4, 0.4);
		body = 0.4;
	}
	float inside = smoothstep(soft, -soft, d);
	float rim = smoothstep(soft * 1.6 + 0.02, 0.0, abs(d));
	float fade = mix(1.0, 0.3, blur);
	vec3 bright_color = mix(tint, tint * 0.25, clamp(rim * 0.75 + mark * (1.0 - blur) * 0.8, 0.0, 1.0));
	float bright_alpha = clamp(inside * body + (rim * 0.75 + mark * inside * 0.6 * (1.0 - blur)) , 0.0, 1.0) * fade;
	vec3 dark_color = tint * (rim * 1.5 + mark * inside * (1.0 - blur) * 0.9 + inside * 0.18) * fade;
	float seen = clamp(max(max(shine.r, shine.g), shine.b), 0.0, 1.0);
	vec2 to_edge = abs(UV * 2.0 - 1.0);
	float square = smoothstep(1.0, 1.0 - 0.05 - 0.4 * blur, max(to_edge.x, to_edge.y));
	if (dark > 0.5) {
		COLOR = vec4(dark_color + shine, clamp(max(inside * 0.6, rim) * fade + seen, 0.0, 1.0));
	} else {
		COLOR = vec4(mix(bright_color, shine, seen), max(bright_alpha, seen));
	}
	COLOR.a *= square;
}
