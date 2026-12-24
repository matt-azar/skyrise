// Round food that bites are taken out of. A bite is a ball: its middle and size.
uniform vec4 bites[10];
uniform int bite_count = 0;

// How far the food still reaches from its upright axis toward `way`, if it was `far`.
float bitten(float far, float high, vec2 way) {
	for (int i = 0; i < bite_count; i++) {
		vec3 to = bites[i].xyz - vec3(0.0, high, 0.0);
		float along = dot(way, to.xz);
		float inside = along * along - dot(to, to) + bites[i].w * bites[i].w;
		if (inside > 0.0 && along > 0.0) {
			far = min(far, max(along - sqrt(inside), 0.004));
		}
	}
	return far;
}
