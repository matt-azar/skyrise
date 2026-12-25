// The sky of Jupiter, by direction: shells of silver, one in another, round the place where the eagle
// comes. Silver and gold on the page mirror it. `dusk` turns the silver to lapis, so that lights show.

uniform float dusk : hint_range(0.0, 1.0) = 0.0;

const vec3 HEART = vec3(0.0, 0.4067, -0.9135); // 24 degrees above the top of the page.
const vec3 LAPIS = vec3(0.0065, 0.0185, 0.075);

float heaven_shell(float angle) { // Which shell, and how far through it.
	return pow(abs(max(angle, 0.0) / 0.2), 0.86);
}

// Only the large forms, for mirrors.
vec3 heaven_soft(vec3 way) {
	float angle = acos(clamp(dot(way, HEART), -1.0, 1.0));
	vec3 day = mix(vec3(1.0, 0.98, 0.92), vec3(0.34, 0.45, 0.72), smoothstep(0.15, 1.5, angle));
	day = mix(day, vec3(0.17, 0.25, 0.5), smoothstep(1.3, 2.7, angle));
	vec3 night = mix(vec3(0.16, 0.24, 0.52), LAPIS * 2.2, smoothstep(0.0, 1.1, angle));
	vec3 color = mix(day, night, dusk);
	float low = smoothstep(0.12, -0.3, way.y);
	return mix(color, mix(vec3(0.34, 0.42, 0.62), vec3(0.03, 0.05, 0.14), dusk), low * 0.85);
}
