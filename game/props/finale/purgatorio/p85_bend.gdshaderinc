// Bends the bough that offers the fruit, more and more toward its thin end. The same is in P85Planting.end_of().
// It lies along +Z from its hinge, and keeps its length.
uniform float arch = 0.0; // How far its end is turned down, in radians.
uniform float bough_long = 2.4;

// Where a point of the straight bough goes. `turn` gives the cosine and the sine for the directions there.
vec3 bend_down(vec3 p, out vec2 turn) {
	float u = clamp(p.z / bough_long, 0.0, 1.2);
	float a = arch;
	float u3 = u * u * u;
	float angle = a * u * u;
	turn = vec2(cos(angle), sin(angle));
	float ahead = u - a * a * u3 * u * u / 10.0 + a * a * a * a * u3 * u3 * u3 / 216.0;
	float down = a * u3 / 3.0 - a * a * a * u3 * u3 * u / 42.0;
	return vec3(p.x, p.y * turn.x - down * bough_long, p.y * turn.y + ahead * bough_long + min(p.z, 0.0));
}

vec3 bend_way(vec3 v, vec2 turn) {
	return vec3(v.x, v.y * turn.x - v.z * turn.y, v.y * turn.y + v.z * turn.x);
}
