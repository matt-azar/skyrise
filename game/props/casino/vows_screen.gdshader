shader_type spatial;
render_mode unshaded;
// The suite's television: 0 off, 1 a test card, 2 the comet, 3 snow, 4 fish.

uniform int channel = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float star(vec2 p, float points, float sharp) {
	float turn = atan(p.y, p.x) * points * 0.5;
	return length(p) / mix(sharp, 1.0, pow(abs(cos(turn)), 3.0));
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(2.6, 2.0);
	vec2 bent = at * (1.0 + 0.06 * dot(at, at));
	float light = 0.0;
	if (channel == 1) {
		vec2 grid = abs(fract(bent * 3.0) - 0.5);
		light = 0.32 + 0.3 * step(0.47, max(grid.x, grid.y));
		float far = length(bent);
		light = mix(light, 0.85, step(far, 0.72));
		light = mix(light, 0.1, step(abs(far - 0.72), 0.02));
		light = mix(light, 0.12, step(star(bent, 8.0, 0.24), 0.6));
		light = mix(light, 0.9, step(far, 0.09));
	} else if (channel == 2) {
		vec2 cell = floor(bent * 22.0);
		float chance = hash(cell);
		light = 0.05 + step(0.965, chance) * step(length(fract(bent * 22.0) - 0.5), 0.2) * (0.5 + 0.4 * sin(TIME * 3.0 + chance * 40.0));
		float go = mod(TIME * 0.11, 1.6) - 0.8;
		vec2 head = vec2(go * 2.0, 0.35 * cos(go * 1.6) - 0.1);
		vec2 off = bent - head;
		off = mat2(vec2(0.97, 0.24), vec2(-0.24, 0.97)) * off;
		float tail = exp(-abs(off.y) * 16.0 / (1.0 - min(off.x, 0.0) * 2.4)) * smoothstep(-1.5, 0.0, off.x) * step(off.x, 0.0);
		light += tail * 0.75 + smoothstep(0.1, 0.0, length(off)) * 1.2;
		light += step(bent.y, -0.99) * 0.0 + step(0.62 + 0.09 * sin(bent.x * 5.0) + 0.05 * sin(bent.x * 13.0), bent.y) * -light;
	} else if (channel == 3) {
		light = hash(floor(bent * vec2(150.0, 110.0)) + fract(TIME * 13.0) * 91.0) * 0.8;
	} else if (channel == 4) {
		light = 0.3 - bent.y * 0.14 + 0.05 * sin(bent.x * 9.0 + TIME + sin(bent.y * 7.0));
		for (int i = 0; i < 6; i++) {
			float k = float(i);
			float way = mod(k, 2.0) * 2.0 - 1.0;
			vec2 fish = bent - vec2(way * (mod(TIME * (0.12 + 0.03 * k) + k * 0.6, 3.4) - 1.7), -0.62 + k * 0.23 + 0.05 * sin(TIME * 1.3 + k));
			fish.x *= way;
			float body = length(fish * vec2(1.0, 2.1)) - 0.12;
			float fin = max(abs(fish.y) - (-fish.x - 0.09) * 0.8, max(-0.21 - fish.x, fish.x + 0.09));
			light = mix(light, 0.85 - 0.1 * k, step(min(body, fin), 0.0));
			light = mix(light, 0.05, step(length(fish - vec2(0.06, -0.012)), 0.013));
		}
	}
	float lines = 0.86 + 0.14 * sin(UV.y * 620.0);
	float edge = smoothstep(1.5, 1.0, length(at * vec2(0.72, 0.95)));
	vec3 glass = vec3(0.03, 0.045, 0.045);
	ALBEDO = glass + (channel == 0 ? vec3(0.0) : vec3(0.72, 0.92, 1.0) * max(light, 0.0) * lines * edge * 1.15);
}
