shader_type spatial;
render_mode cull_back;
// The glass of a microfilm reader: film sliding over a lamp, thrown up from
// behind. Film places are in page heights: x runs along the reel, y down a page.
uniform sampler2D page_a : source_color, filter_linear, repeat_disable;
uniform sampler2D page_b : source_color, filter_linear, repeat_disable;
uniform sampler2D page_c : source_color, filter_linear, repeat_disable;
uniform vec3 slots = vec3(-9.0); // Which frame each of them holds.
uniform float aspect = 0.68;
uniform float gap = 0.09;
uniform float frames = 7.0;
uniform vec2 middle = vec2(0.0, 0.5);
uniform float view_height = 1.06;
uniform float screen_aspect = 0.9;
uniform float blur = 0.0; // Out of focus, in screen heights.
uniform float streak = 0.0; // How far the film moves in one blink, in page heights.
uniform float lamp = 0.0;
uniform float negative = 0.0;
uniform float worn = 0.0;
uniform bool film = false;
uniform float strength = 1.15;
varying vec2 glass;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// How much of the lamp the film lets through, as a positive print.
float through(vec2 at) {
	float pitch = aspect + gap;
	float frame = floor(at.x / pitch + 0.5);
	float x = (at.x - frame * pitch) / aspect + 0.5;
	if (frame < 0.0 || frame > frames - 1.0) {
		return mix(0.93, 0.07, negative); // Clear leader, whichever way it is printed.
	}
	if (x < 0.0 || x > 1.0 || at.y < 0.0 || at.y > 1.0) {
		return 0.03;
	}
	vec2 uv = vec2(x, at.y);
	vec3 paper;
	if (frame == slots.x) {
		paper = textureLod(page_a, uv, 0.0).rgb;
	} else if (frame == slots.y) {
		paper = textureLod(page_b, uv, 0.0).rgb;
	} else if (frame == slots.z) {
		paper = textureLod(page_c, uv, 0.0).rgb;
	} else {
		// Not drawn yet. It only shows while the film flies by.
		float line = step(0.35, fract(uv.y * 62.0)) * step(0.07, uv.y);
		float column = step(0.06, fract(uv.x * 4.0)) * step(0.3, noise(vec2(floor(uv.x * 4.0) + frame * 7.0, floor(uv.y * 9.0))));
		return 0.86 - 0.42 * line * column;
	}
	return dot(paper, vec3(0.36, 0.42, 0.22)) * 1.1;
}

void vertex() {
	glass = UV;
}

void fragment() {
	ALBEDO = vec3(0.035, 0.037, 0.036);
	ROUGHNESS = 0.32;
	SPECULAR = 0.4;
	if (lamp > 0.001) {
		vec2 c = glass - 0.5;
		// The lens bows straight lines a little toward the corners.
		vec2 bent = c * (1.0 + 0.055 * dot(c, c));
		vec2 at = middle + bent * vec2(screen_aspect, 1.0) * view_height;
		float dot_size = fwidth(at.y) * 0.55;
		float reach = max(dot_size, blur * view_height);
		float light = 0.0;
		float turn = blur > 0.002 || streak != 0.0 ? hash(glass * 913.0) * 6.2832 : 0.0;
		const int TAPS = 16;
		for (int i = 0; i < TAPS; i++) {
			float f = (float(i) + 0.5) / float(TAPS);
			float a = float(i) * 2.39996 + turn;
			vec2 spread = vec2(cos(a), sin(a)) * sqrt(f) * reach;
			spread.x += (f - 0.5) * streak;
			light += film ? through(at + spread) : 0.95;
		}
		light /= float(TAPS);
		light = mix(light, 0.97 - light, negative);
		if (film) {
			// Scratches run along the film, so they stand still while it moves.
			float row = floor(at.y * 260.0);
			float scratch = step(0.988 - worn * 0.03, hash(vec2(row, 3.0)));
			scratch *= smoothstep(0.35, 0.6, noise(vec2(at.x * 1.7, row)));
			scratch *= smoothstep(0.5, 0.2, abs(fract(at.y * 260.0) - 0.5));
			light = mix(light, 0.9, scratch * 0.4 / (1.0 + abs(streak) * 4.0));
			// Specks ride along with it, and blur away at speed.
			vec2 cell = floor(at * 46.0);
			float speck = step(0.982 - worn * 0.03, hash(cell));
			vec2 off = fract(at * 46.0) - 0.3 - 0.4 * vec2(hash(cell + 7.0), hash(cell + 13.0));
			speck *= smoothstep(0.16, 0.05, length(off) * (0.6 + hash(cell + 3.0)));
			light *= 1.0 - 0.7 * speck * clamp(1.0 - abs(streak) * 12.0, 0.0, 1.0);
			light *= 0.965 + 0.07 * (hash(floor(at * 900.0)) - 0.5) + 0.05 * (noise(at * 9.0) - 0.5);
			light *= 1.0 - worn * 0.4 * smoothstep(0.55, 0.8, noise(at * 3.1 + 4.0));
		}
		// Dust and a hair on the platen never move.
		vec2 spot = glass * vec2(screen_aspect, 1.0);
		vec2 mote = floor(spot * 23.0);
		vec2 in_mote = fract(spot * 23.0) - vec2(hash(mote + 1.7), hash(mote + 9.1));
		light *= 1.0 - 0.35 * step(0.94, hash(mote + 31.0)) * smoothstep(0.11, 0.02, length(in_mote));
		float hair = abs(length(spot - vec2(0.78, 0.98)) - 0.16 - 0.012 * sin(spot.x * 40.0));
		light *= 1.0 - 0.5 * smoothstep(0.0022, 0.0006, hair) * step(spot.y, 0.9) * step(0.71, spot.x);
		// Hot in the middle, dim toward the corners.
		float fall = 1.08 - 1.15 * dot(c, c);
		vec3 warm = mix(vec3(1.0, 0.86, 0.62), vec3(1.0, 0.975, 0.87), clamp(light * 1.2, 0.0, 1.0));
		light = pow(max(light, 0.0), 1.15) + 0.012;
		vec2 edge = smoothstep(vec2(0.0), vec2(0.012, 0.011), min(glass, 1.0 - glass));
		EMISSION = warm * light * fall * lamp * strength * edge.x * edge.y;
	}
}
