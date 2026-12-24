shader_type spatial;
// Water falling in threads. Works on any upright shape around the y axis.
render_mode cull_disabled, shadows_disabled, depth_draw_never;

varying vec3 place;

float hash(float n) {
	return fract(sin(n * 91.7) * 4371.3);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	float strand = floor((atan(place.x, place.z) / TAU + 0.5) * 64.0 + length(place.xz) * 90.0);
	float across = fract((atan(place.x, place.z) / TAU + 0.5) * 64.0 + length(place.xz) * 90.0) - 0.5;
	float run = fract(place.y * (0.9 + hash(strand) * 0.6) + TIME * (2.6 + hash(strand + 3.0)) + hash(strand + 7.0));
	float drop = smoothstep(0.0, 0.25, run) * smoothstep(1.0, 0.45, run) * smoothstep(0.42, 0.1, abs(across));
	ALBEDO = vec3(0.78, 0.86, 0.86);
	ROUGHNESS = 0.1;
	ALPHA = drop * 0.42 * step(0.35, hash(strand + 11.0));
}
