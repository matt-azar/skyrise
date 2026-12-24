shader_type spatial;
// The pace lights along the inside of the track. Each lens knows how far round it
// is, and `now` is where the light has got to.

uniform float now = -1.0;
uniform float lap = 131.9;

varying flat float place;

void vertex() {
	place = INSTANCE_CUSTOM.r;
}

void fragment() {
	float behind = mod(now - place + lap, lap);
	float lit = now < 0.0 ? 0.0 : (1.0 - smoothstep(0.0, 3.2, behind)) * step(behind, 3.2);
	lit = lit * lit;
	ALBEDO = mix(vec3(0.42, 0.27, 0.07), vec3(1.0, 0.75, 0.3), lit);
	EMISSION = vec3(1.0, 0.62, 0.12) * lit * 7.0;
	ROUGHNESS = 0.18;
}
