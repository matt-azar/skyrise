// Light in the long range. It repeats every 2.4 m, as everything there does, and
// reaches only as far as the bulbs near the player.

uniform vec3 mouth; // The prop's origin in the world. The range runs toward -Z.
uniform float deep = -20.0; // How far in the player is.
uniform float lit = 0.0; // Whether the timer runs.

float burning(float d) {
	return 1.0 - smoothstep(2.4, 6.2, abs(d - deep));
}

vec3 light_at(vec3 p, vec3 n) {
	float d = -p.z;
	float first = floor((d - 1.2) / 2.4) - 1.0;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float at = 1.2 + 2.4 * (first + float(i));
		vec3 to = vec3(0.0, 2.42, -at) - p;
		float r = length(to);
		float face = clamp(dot(n, to / r) * 0.8 + 0.2, 0.0, 1.0);
		sum += vec3(1.0, 0.8, 0.55) * burning(at) * face * 1.25 / (0.35 + r * r);
	}
	// Without the bulbs it is as dim as the other aisles.
	return sum * lit + vec3(0.1, 0.13, 0.15) * (0.75 + 0.25 * n.y) * burning(d);
}
