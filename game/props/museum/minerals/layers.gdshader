shader_type spatial;
// The cut face of the Earth. `at` runs from -1 to 1 across the disc.

uniform float radius = 0.55;

varying vec2 at;

void vertex() {
	at = VERTEX.xy / radius;
}

float grit(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float r = length(at);
	// True to scale: 1221, 3480, 5711 and 6336 of 6371 km.
	vec3 color = vec3(1.0, 0.93, 0.7);
	float heat = 1.5;
	if (r > 0.192) { color = mix(vec3(1.0, 0.62, 0.16), vec3(0.95, 0.38, 0.07), (r - 0.192) / 0.354); heat = 0.9; }
	if (r > 0.546) { color = mix(vec3(0.62, 0.17, 0.06), vec3(0.4, 0.12, 0.06), (r - 0.546) / 0.35); heat = 0.35; }
	if (r > 0.896) { color = mix(vec3(0.36, 0.16, 0.08), vec3(0.24, 0.13, 0.08), (r - 0.896) / 0.099); heat = 0.12; }
	if (r > 0.99) { color = vec3(0.16, 0.12, 0.09); heat = 0.0; }
	float slow = sin(atan(at.y, at.x) * 7.0 + r * 9.0) * 0.5 + 0.5;
	color *= 0.86 + 0.16 * grit(at * 170.0) + 0.1 * slow * step(0.192, r) * step(r, 0.99);
	ALBEDO = color * 0.7;
	EMISSION = color * heat * 0.45;
	ROUGHNESS = 0.6;
}
