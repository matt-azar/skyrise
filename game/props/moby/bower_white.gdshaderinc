// The white room has its own light, the same whatever the hour, so that at the end every
// white in it can be the same white. `blank` is how far that has gone. What the visitor is
// near keeps its shape.

uniform float blank = 0.0;
uniform float dusk = 0.0; // The lamp turned down.
uniform vec3 visitor = vec3(0.0, -99.0, 0.0);

const vec3 NOTHING = vec3(0.80, 0.81, 0.82) * 1.8;

float gone(vec3 at) {
	float near = smoothstep(1.0, 3.4, distance(at, visitor));
	float far = smoothstep(0.0, 1.0, blank * 1.7 - (1.0 - smoothstep(2.0, 9.0, distance(at, visitor))) * 0.7);
	return clamp(far * mix(0.12, 1.0, near), 0.0, 1.0);
}

vec3 white(vec3 color, vec3 normal, vec3 at) {
	float light = 0.72 + 0.25 * normal.y + 0.16 * dot(normal, vec3(-0.75, 0.0, 0.66));
	vec3 lit = color * light * 1.75;
	lit = mix(lit, NOTHING, gone(at));
	return lit * mix(vec3(1.0), vec3(0.20, 0.215, 0.24), dusk);
}
