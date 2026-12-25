// The wind on level 83. It goes round the mountain with the runners.

vec3 p83_wind_way(vec3 at) {
	return normalize(vec3(at.z, 0.0, -at.x) + vec3(0.0001, 0.0, 0.0));
}

// How hard it blows at a place now, in gusts that travel along the track.
float p83_gust(vec3 at) {
	float along = atan(-at.z, at.x) * 36.0;
	return 0.55 + 0.30 * sin(along * 0.35 - TIME * 2.6) + 0.15 * sin(along * 1.3 - TIME * 6.1 + at.y);
}
