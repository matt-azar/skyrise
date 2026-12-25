// Fortune's wheel in the light of B13: its shadow, and the gleams it throws back.
// The wheel turns in a plane that faces south, and the light stands behind and above it.

uniform float wheel_turn = 0.0; // Radians.
uniform vec3 wheel_at = vec3(0.0, 18.0, 0.0);

float wheel_bar(float off, float half_width, float soft) {
	return 1.0 - smoothstep(half_width - soft, half_width + soft, abs(off));
}

// How much of the light comes past the wheel to a place.
float wheel_passes(vec3 at, vec3 light) {
	vec3 way = light - at;
	float t = (wheel_at.z - at.z) / (abs(way.z) < 0.001 ? 0.001 : way.z);
	vec2 q = (at + way * t - wheel_at).xy;
	float r = length(q);
	float soft = 0.03 + 0.011 * t * length(way);
	float turned = atan(q.x, q.y) - wheel_turn;
	float eighth = (fract(turned / 0.785398 + 0.5) - 0.5) * 0.785398;
	float dark = wheel_bar(r - 10.15, 0.85, soft);
	dark = max(dark, wheel_bar(r - 5.15, 0.45, soft));
	dark = max(dark, wheel_bar(r, 1.5, soft));
	dark = max(dark, wheel_bar(eighth * r, 0.36, soft) * step(r, 10.5));
	dark = max(dark, wheel_bar(length(vec2(eighth * r, (r - 12.0) * 0.7)), 0.8, soft));
	dark = max(dark, wheel_bar(length(vec2(q.x * 2.3, q.y + 0.4)), 3.6, soft)); // Fortune.
	dark = max(dark, wheel_bar(q.x, 0.35, soft) * step(0.0, q.y));
	return 1.0 - dark * 0.93 * step(0.0, t) * step(t, 1.0);
}

// The lit gold in the middle of the hall lights everything around it, from low down.
vec3 wheel_bounce(vec3 at, vec3 normal, float open) {
	vec3 way = wheel_at - vec3(0.0, 13.0, 0.0) - at;
	float far = length(way);
	float lit = clamp((dot(normal, way / far) + 0.1) / 1.1, 0.0, 1.0);
	return vec3(1.0, 0.70, 0.34) * lit * lit * open * (1.1 * exp(-far * 0.03));
}

// Gold light that the spokes and the rim throw about. It wanders the other way round.
float wheel_gleam(vec3 at) {
	vec2 q = at.xz - wheel_at.xz;
	float r = length(q);
	float a = atan(q.x, q.y) + wheel_turn * 2.0;
	float ray = pow(max(0.0, cos(a * 8.0 + sin(r * 0.22) * 1.4)), 26.0);
	float spot = 0.5 + 0.5 * sin(r * 0.75 - wheel_turn * 11.0 + sin(a * 3.0) * 2.0);
	return ray * spot * spot * smoothstep(3.0, 9.0, r) * (1.0 - smoothstep(20.0, 34.0, length(at - vec3(wheel_at.x, 0.0, wheel_at.z))));
}
