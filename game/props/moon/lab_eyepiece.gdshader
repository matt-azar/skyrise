shader_type spatial;
// A slice of rock thin enough to see through, in a polarizing microscope. Between crossed filters each
// crystal shines or goes dark as the stage turns, in a color that depends on what it is.
render_mode unshaded, shadows_disabled, fog_disabled, depth_test_disabled;

uniform float stage = 0.0;
uniform float crossed = 1.0;
uniform float blur = 0.0;
uniform vec2 seed = vec2(0.0);
uniform vec3 plain : source_color = vec3(0.8, 0.7, 0.55);
uniform float grain = 6.0;
uniform float laths = 0.0;
uniform float twins = 0.0;
uniform float opaque = 0.0;
uniform float beads = 0.0;
uniform float holes = 0.0;
uniform float broken = 0.0;
uniform float colors = 0.8;

float hash(vec2 q) {
	vec3 k = fract(vec3(q.xyx) * vec3(0.1031, 0.1030, 0.0973));
	k += dot(k, k.yzx + 33.33);
	return fract((k.x + k.y) * k.z);
}

float noise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// How near the edge of its crystal a point is, and which crystal.
vec2 crystal(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	float one = 9.0;
	float two = 9.0;
	float id = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 g = vec2(float(x), float(y));
		float h = hash(floor(i + g + 0.5));
		vec2 o = g + vec2(h, fract(h * 97.31)) * 0.86 + 0.07 - f;
		float d = dot(o, o) * (0.7 + 0.6 * fract(h * 41.7));
		if (d < one) { two = one; one = d; id = h; } else if (d < two) two = d;
	}
	return vec2(sqrt(two) - sqrt(one), fract(id * 733.1));
}

// Round things: how deep inside, and which.
vec2 round_one(vec2 q, float share) {
	vec2 i = floor(q);
	vec2 best = vec2(-1.0, 0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 g = floor(i + vec2(float(x), float(y)) + 0.5);
		float h = hash(g + 5.0);
		if (h > share) continue;
		float r = 0.2 + 0.28 * fract(h * 57.9);
		float d = 1.0 - length(q - g - 0.5 - (vec2(fract(h * 31.3), fract(h * 71.9)) - 0.5) * 0.5) / r;
		if (d > best.x) best = vec2(d, fract(h * 311.7));
	}
	return best;
}

// The colors that thickness and crystal make together, first gray, then yellow, red, blue and on.
vec3 interference(float r) {
	return 0.5 - 0.5 * cos(TAU * r / vec3(0.65, 0.545, 0.445));
}

vec3 slice(vec2 q) {
	vec2 bent = q + (vec2(noise(q * 7.0), noise(q * 7.0 + 9.0)) - 0.5) * 0.09;
	float scale = grain * 1.5;
	if (broken > 0.0) {
		vec2 piece = crystal(bent * 1.7);
		scale *= mix(1.0, 0.45 + 3.2 * piece.y, broken);
		bent += piece.y * 13.0;
	}
	vec2 one = crystal(bent * scale);
	float angle = one.y * PI + stage;
	float slow = colors * (0.3 + 1.15 * fract(one.y * 17.3));
	float dirt = 0.85 + 0.3 * noise(q * 40.0);
	vec3 tint = mix(plain, plain * vec3(0.92, 1.0, 0.86), fract(one.y * 5.7)) * dirt;
	float edge = smoothstep(0.0, 0.05, one.x);
	if (twins > 0.0) {
		float way = one.y * 9.0;
		float stripe = step(0.5, fract(dot(q, vec2(cos(way), sin(way))) * (9.0 + 12.0 * one.y) + 0.25 * noise(q * 3.0)));
		angle += stripe * 0.62;
		slow = 0.2 + 0.05 * one.y;
	}
	for (int layer = 0; layer < 3; layer++) { // Needles of feldspar, every way.
		vec2 cell = q * (3.4 + float(layer) * 1.7) + float(layer) * 17.0;
		vec2 i = floor(cell);
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
			vec2 g = floor(i + vec2(float(x), float(y)) + 0.5);
			float h = hash(g + 40.0);
			if (h > laths) continue;
			float way = fract(h * 83.1) * PI;
			vec2 o = cell - g - 0.5 - (vec2(fract(h * 13.7), fract(h * 29.3)) - 0.5) * 0.7;
			o = vec2(dot(o, vec2(cos(way), sin(way))), dot(o, vec2(-sin(way), cos(way))));
			float inside = min(0.62 - abs(o.x), (0.055 + 0.05 * fract(h * 7.7) - abs(o.y)) * 4.0);
			if (inside > 0.0) {
				angle = way + stage + step(0.0, o.y) * 0.5;
				slow = 0.21;
				tint = vec3(0.93, 0.92, 0.88) * dirt;
				edge = smoothstep(0.0, 0.03, inside);
			}
		}
	}
	float light = pow(sin(2.0 * angle), 2.0);
	vec3 between = interference(slow) * (light * 0.95 + 0.02);
	vec3 straight = tint * mix(0.55, 1.0, edge);
	between *= mix(0.4, 1.0, edge);
	if (beads > 0.0) {
		vec2 bead = round_one(q * 4.2, beads);
		vec2 small = round_one(q * 9.0 + 4.0, beads * 0.8);
		if (small.x > bead.x) bead = small;
		float in_it = smoothstep(0.0, 0.05, bead.x);
		vec3 glass = plain * (0.75 + 0.4 * smoothstep(0.0, 0.7, bead.x)) * (0.8 + 0.4 * bead.y);
		glass = mix(glass, vec3(0.06, 0.04, 0.03), step(0.86, bead.y));
		straight = mix(vec3(0.86, 0.84, 0.78) * dirt, glass * mix(0.35, 1.0, smoothstep(0.0, 0.12, bead.x)), in_it);
		between = mix(vec3(0.03), vec3(0.012), in_it) + plain * 0.05 * smoothstep(0.12, 0.0, abs(bead.x - 0.05));
	}
	if (holes > 0.0) {
		vec2 hole = round_one(q * 2.3 + 8.0, holes);
		float in_it = smoothstep(0.0, 0.03, hole.x);
		straight = mix(straight, vec3(0.95, 0.94, 0.9), in_it) * (1.0 - 0.6 * smoothstep(0.06, 0.0, abs(hole.x)));
		between = mix(between, vec3(0.015), in_it);
	}
	if (opaque > 0.0) {
		vec2 dark = crystal(bent * grain * 1.7 + 31.0);
		float black = opaque > 0.99 ? 1.0 : step(dark.y, opaque * 0.8) * smoothstep(0.0, 0.03, dark.x - 0.12 + opaque * 0.12);
		straight *= 1.0 - 0.97 * black;
		between *= 1.0 - 0.99 * black;
	}
	return mix(straight, between * 1.25, crossed);
}

void fragment() {
	vec2 from = (UV - 0.5) * 2.0;
	float edge = length(from);
	vec2 q = mat2(vec2(cos(stage), sin(stage)), vec2(-sin(stage), cos(stage))) * from * 0.62 + seed;
	vec3 seen = vec3(0.0);
	if (edge < 0.95) {
		if (blur < 0.01) {
			seen = slice(q);
		} else {
			for (int i = 0; i < 5; i++) {
				float a = float(i) * 1.2566 + 0.4;
				seen += slice(q + vec2(cos(a), sin(a)) * blur * 0.09) / 5.0;
			}
		}
	}
	seen *= 1.1 - 0.4 * edge * edge;
	float hairs = smoothstep(0.004, 0.0015, abs(from.x)) + smoothstep(0.004, 0.0015, abs(from.y));
	seen *= 1.0 - 0.6 * clamp(hairs, 0.0, 1.0);
	seen += vec3(0.05) * clamp(hairs, 0.0, 1.0) * crossed;
	ALBEDO = seen * smoothstep(0.93, 0.905, edge);
}
