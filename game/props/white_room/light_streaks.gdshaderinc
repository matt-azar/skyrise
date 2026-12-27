// Long smears of colored light rushing from a far point, shared by the passage's
// walls and by the journey through the slab. `along` is depth, `across` is where
// on the wall. Everything moves, but nothing flashes.

float streak_hash(vec2 at) {
	vec3 mixed = fract(vec3(at.xyx) * 0.1031);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float streak_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(streak_hash(cell), streak_hash(floor(cell + vec2(1, 0) + 0.5)), part.x),
			mix(streak_hash(floor(cell + vec2(0, 1) + 0.5)), streak_hash(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

vec3 streak_color(float where) {
	return 0.5 + 0.5 * cos(6.28318 * (where + vec3(0.0, 0.33, 0.62)));
}

vec3 streaks(float across, float along, float time) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float layer = float(i);
		float fine = 5.0 + layer * 11.0;
		float line = streak_noise(vec2(across * fine + layer * 17.0, 3.0 * layer));
		float run = streak_noise(vec2(along * (0.42 - layer * 0.1) - time * (1.3 + layer * 0.9) + line * 9.0, floor(across * fine) + layer * 40.0));
		float bright = pow(run * line * 1.55, 3.0 + layer * 0.6);
		sum += streak_color(across * 0.55 + layer * 0.21 + along * 0.02 - time * 0.035) * bright * (1.3 - layer * 0.25);
	}
	return sum;
}
