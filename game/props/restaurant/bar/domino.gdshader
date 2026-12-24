shader_type spatial;
// One domino: a bone face with its pips, on an ebony back.

instance uniform vec2 pips = vec2(6.0, 6.0);
instance uniform float glow = 0.0; // The one in hand that is chosen.

varying vec3 at;
varying float face;

float dot_at(vec2 p, vec2 spot) {
	return smoothstep(0.0021, 0.0017, distance(p, spot));
}

// The pips of one square, from its middle.
float square(vec2 p, float n) {
	const float s = 0.0062;
	float ink = 0.0;
	if (mod(n, 2.0) > 0.5) { ink += dot_at(p, vec2(0.0)); }
	if (n > 1.5) { ink += dot_at(p, vec2(-s, -s)) + dot_at(p, vec2(s, s)); }
	if (n > 3.5) { ink += dot_at(p, vec2(-s, s)) + dot_at(p, vec2(s, -s)); }
	if (n > 5.5) { ink += dot_at(p, vec2(0.0, -s)) + dot_at(p, vec2(0.0, s)); }
	return clamp(ink, 0.0, 1.0);
}

void vertex() {
	at = VERTEX;
	face = NORMAL.y;
}

void fragment() {
	vec3 bone = vec3(0.86, 0.81, 0.68);
	vec3 color = at.y > 0.0 ? bone : vec3(0.03, 0.022, 0.02);
	if (face > 0.7) {
		float ink = square(at.xz + vec2(0.0115, 0.0), pips.x) + square(at.xz - vec2(0.0115, 0.0), pips.y);
		ink = max(ink, smoothstep(0.0007, 0.0004, abs(at.x)) * step(abs(at.z), 0.0088));
		float pin = smoothstep(0.0013, 0.001, length(at.xz)); // The brass pin that holds it together.
		color = mix(mix(color, vec3(0.03), clamp(ink, 0.0, 1.0)), vec3(0.6, 0.42, 0.16), pin);
	}
	ALBEDO = color;
	EMISSION = color * glow;
	ROUGHNESS = 0.3;
}
