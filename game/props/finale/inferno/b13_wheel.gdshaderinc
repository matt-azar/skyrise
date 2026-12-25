// Fortune's wheel in the light of B13: its shadow, and the gleams it throws back.
// The wheel turns in a plane that faces south, and the light stands behind and above it.

uniform float wheel_turn = 0.0; // Radians.
uniform vec3 wheel_at = vec3(0.0, 18.0, 0.0);

// The two numbers that turn a place back with the wheel.
vec2 wheel_way() {
	return vec2(cos(wheel_turn), sin(wheel_turn));
}

// How much of the light comes past the wheel to a place.
float wheel_passes(vec3 at, vec3 light, vec2 turned) {
	vec3 way = light - at;
	float t = (wheel_at.z - at.z) / (abs(way.z) < 0.001 ? 0.001 : way.z);
	if (t < 0.0 || t > 1.0) {
		return 1.0;
	}
	vec2 q = (at + way * t - wheel_at).xy;
	float r = length(q);
	float soft = 0.03 + 0.011 * t * length(way);
	// The eight spokes are alike, so one of them is enough.
	vec2 e = abs(vec2(q.x * turned.x - q.y * turned.y, q.x * turned.y + q.y * turned.x));
	e = vec2(min(e.x, e.y), max(e.x, e.y));
	vec2 slant = abs(vec2(e.x - e.y, e.x + e.y)) * 0.70711;
	e = slant.x < e.x ? slant : e;
	// How far it is to the nearest edge, and less than nothing inside.
	float off = min(abs(r - 10.15) - 0.85, abs(r - 5.15) - 0.45);
	off = min(off, r - 1.5);
	off = min(off, max(e.x - 0.36, r - 10.5));
	off = min(off, length(vec2(e.x, (r - 12.0) * 0.7)) - 0.8);
	off = min(off, length(vec2(q.x * 2.3, q.y + 0.4)) - 3.6); // Fortune.
	off = min(off, max(abs(q.x) - 0.35, -q.y));
	return 0.07 + 0.93 * smoothstep(-soft, soft, off);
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
