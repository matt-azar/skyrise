shader_type spatial;
// Chocolate sliding down in folds.
varying vec3 place;

void vertex() {
	place = VERTEX;
	float angle = atan(VERTEX.x, VERTEX.z);
	float fold = sin(angle * 9.0 + sin(VERTEX.y * 22.0 + TIME * 5.0) * 0.6) * 0.006;
	VERTEX += NORMAL * fold * step(abs(NORMAL.y), 0.7);
}

void fragment() {
	float angle = atan(place.x, place.z);
	float sheen = sin(angle * 9.0 + sin(place.y * 40.0 + TIME * 6.0) * 1.2) * 0.5 + 0.5;
	ALBEDO = mix(vec3(0.045, 0.014, 0.006), vec3(0.13, 0.045, 0.02), sheen);
	ROUGHNESS = 0.1 + 0.08 * sheen;
	SPECULAR = 0.7;
}
