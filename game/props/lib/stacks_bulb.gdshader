shader_type spatial;
// Bare bulbs, many in one mesh. Red in a copy's color is how brightly it burns.

varying flat float lit;

void vertex() {
	lit = COLOR.r;
}

void fragment() {
	float middle = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = vec3(0.32, 0.29, 0.22);
	ROUGHNESS = 0.15;
	EMISSION = mix(vec3(1.0, 0.66, 0.32) * 1.5, vec3(1.0, 0.86, 0.6) * 4.0, middle) * lit;
}
