// Light on the cloth of B11. It is worked out here and not taken from the lamps, so that both sides of a cloth
// get it and some shines through, and so that it looks the same before and after a bake.

uniform vec3 warm : source_color = vec3(1.0, 0.68, 0.38);
uniform vec3 dusk : source_color = vec3(0.42, 0.34, 0.8);

// Light that falls on a side, from a lamp on that side and through the cloth from one behind it.
float cloth_side(vec3 n, vec3 way, float through) {
	float c = dot(n, way);
	return max(c * 0.8 + 0.2, 0.0) + through * max(-c * 0.7 + 0.3, 0.0);
}

// `lamp` is the nearest one, in the world, and `open_` how far from other cloth and folds a point is, from 0 to 1.
vec3 cloth_light(vec3 at, vec3 n, vec3 lamp, float strength, float middle, float open_) {
	vec3 to = lamp - at;
	float far = length(to);
	vec3 light = warm * strength * cloth_side(n, to / max(far, 0.01), 0.75) / (1.0 + far * far * 0.22);
	// The evening comes down the shaft.
	light += dusk * middle * (0.24 + 0.36 * cloth_side(n, vec3(0.0, 1.0, 0.0), 0.6));
	return light * mix(0.42, 1.0, open_);
}
