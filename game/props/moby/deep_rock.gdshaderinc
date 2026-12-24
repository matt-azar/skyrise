// Rock, for the cliffs that are there and for those that only seem to go on past the walls.

float rock_height(vec2 at) {
	return texture(grain, at * vec2(0.17, 0.23)).r + 0.5 * texture(grain, at * vec2(0.6, 0.75) + 0.3).r + 0.22 * texture(grain, at * 2.3).r + 0.16 * texture(grain, at * 6.1).r;
}

vec3 rock_color(vec2 at, vec3 base, vec3 light) {
	float h = rock_height(at);
	float lower = rock_height(at + vec2(0.05, 0.11));
	float cut = smoothstep(0.6, 1.05, h); // Cracks and hollows are dark
	return base * light * clamp(1.0 + (h - lower) * 3.2, 0.3, 1.9) * mix(0.45, 1.1, cut);
}
