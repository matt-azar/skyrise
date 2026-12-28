// The lamps of B13 as far as gold mirrors them. The baked lamps themselves throw no highlights, so what
// glitters here works it out from where they hang. Places are from the middle of the level's elevator.
// tools/floors/inferno/b13.py has the same list in LIGHTS.
const float B13_GROUND = -59.0;
const int B13_LAMPS = 9;
const vec3 B13_AT[B13_LAMPS] = vec3[](vec3(-14.0, 2.5, 11.0), vec3(-14.0, 2.5, 17.0), vec3(-13.0, 3.6, -1.6), vec3(11.5, 2.5, 11.0), vec3(11.5, 2.5, 17.4), vec3(14.0, 2.6, 24.2), vec3(-4.0, 3.2, 27.2), vec3(4.0, 3.2, 27.2), vec3(-13.4, 2.5, 22.6));

// How much of a lamp a small bright face throws to the eye. `sharp` is about 20 for old metal and 90 for new.
float b13_glint(vec3 at, vec3 normal, vec3 eye, float sharp) {
	vec3 view = normalize(eye - at + vec3(1e-6));
	float sum = 0.0;
	for (int i = 0; i < B13_LAMPS; i++) {
		vec3 way = B13_AT[i] + vec3(0.0, B13_GROUND, 0.0) - at;
		float far = dot(way, way);
		if (far < 110.0) {
			vec3 half_way = normalize(way / sqrt(max(far, 1e-4)) + view + vec3(1e-6));
			sum += pow(max(dot(normal, half_way), 0.0), sharp) / (1.0 + far * 0.10) * (1.0 - far / 110.0);
		}
	}
	return sum;
}
