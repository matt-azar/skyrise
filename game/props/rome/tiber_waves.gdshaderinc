// The flood that the player swims. tiber_swim.gd has the same sums, to float the eyes on it.
uniform vec3 eye = vec3(0.0); // Where the swimmer's eyes are in the river, in meters.
uniform vec3 globe_at = vec3(0.0); // Where they are in the building.
uniform float clock = 0.0;
uniform vec3 breaker = vec3(0.0, 1.0, -99.0); // The way a great wave goes, and how far its crest is past the eyes.
const float SMALL = 0.125; // The river is drawn this many times smaller than life, close to the eyes.

float billow(float x) {
	return exp(sin(x) - 1.0);
}

float swell(vec2 p) {
	return 0.62 * billow(dot(p, vec2(0.38, 0.22)) + clock * 1.05)
			+ 0.36 * billow(dot(p, vec2(-0.30, 0.66)) + clock * 1.45 + 1.0)
			+ 0.20 * billow(dot(p, vec2(1.10, -0.52)) + clock * 2.0 + 2.3)
			+ 0.10 * billow(dot(p, vec2(0.55, 1.75)) + clock * 2.7 + 4.0);
}

float breaking(vec2 p) {
	float past = dot(p - eye.xz, breaker.xy) - breaker.z;
	return 1.25 * exp(-past * past * (past > 0.0 ? 0.45 : 0.10));
}

float river(vec2 p) {
	return swell(p) + breaking(p);
}
