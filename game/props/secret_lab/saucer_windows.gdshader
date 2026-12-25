shader_type spatial;
render_mode unshaded, shadows_disabled;
// A window somebody has just gone to. INSTANCE_CUSTOM holds when it lights, a number of
// its own, and for how long.

uniform float now = 0.0;

varying float light;
varying float seed;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
	light = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(INSTANCE_CUSTOM.z - 1.5, INSTANCE_CUSTOM.z, age));
	light *= 1.0 - 0.5 * step(0.18, age) * step(age, 0.26); // A tube that needs two tries.
	if (light <= 0.001) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 color = mix(vec3(1.0, 0.74, 0.44), vec3(1.0, 0.90, 0.72), fract(seed * 7.0));
	color = mix(color, vec3(0.72, 0.84, 1.0), step(0.86, seed));
	// The lamp hangs a little above the middle, and somebody may stand in front of it.
	vec2 p = UV - vec2(0.5, 0.36);
	float room = 0.65 + 0.6 * exp(-dot(p, p) * 7.0);
	vec2 who = (UV - vec2(0.3 + 0.4 * fract(seed * 13.0), 0.62)) * vec2(1.0, 0.8);
	float head = length((who + vec2(0.0, 0.17)) * vec2(1.3, 1.0)) - 0.085;
	float body = max(abs(who.x) - 0.14 + 0.05 * smoothstep(0.0, -0.1, who.y), -who.y - 0.10);
	float shape = 1.0 - smoothstep(0.0, 0.02, min(head, body));
	room *= 1.0 - 0.8 * shape * step(0.45, fract(seed * 31.0));
	ALBEDO = color * room * 1.35 * light;
}
