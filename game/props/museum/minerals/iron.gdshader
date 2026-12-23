shader_type spatial;
// The etched face of an iron meteorite: crossing plates of two nickel-iron
// alloys, which take a million years to grow a millimeter or so.

uniform float plates = 75.0; // For each meter.

varying vec3 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float shade = 0.2;
	float shine = 0.35;
	for (int i = 0; i < 4; i++) { // Four sets, cut at the angles of an octahedron.
		float angle = 0.35 + float(i) * 0.86;
		vec2 along = vec2(cos(angle), sin(angle));
		vec2 q = vec2(dot(spot.xy, along) * 9.0, dot(spot.xy, vec2(-along.y, along.x)) * plates);
		float row = floor(q.y);
		q.x += hash(vec2(row, float(i))) * 7.0;
		float here = hash(vec2(floor(q.x), row) + float(i) * 17.0);
		if (here > 0.52) {
			float across = abs(fract(q.y) - 0.5) * 2.0;
			float body = smoothstep(1.0, 0.86, across);
			shade = mix(shade, 0.22 + 0.36 * hash(vec2(here, 3.0)), body);
			shine = mix(0.2, 0.42 + 0.12 * float(i % 2), body);
			shade += (1.0 - body) * 0.35 * smoothstep(0.86, 0.95, across);
		}
	}
	ALBEDO = vec3(0.78, 0.77, 0.74) * shade;
	METALLIC = 0.75;
	ROUGHNESS = shine;
}
