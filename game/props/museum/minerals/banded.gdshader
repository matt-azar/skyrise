shader_type spatial;
// Stone that grew in rings, such as malachite and agate.

uniform vec3 dark : source_color = vec3(0.01, 0.12, 0.07);
uniform vec3 middle : source_color = vec3(0.05, 0.4, 0.25);
uniform vec3 light : source_color = vec3(0.35, 0.75, 0.55);
uniform float bands = 70.0; // For each meter.
uniform float eyes = 9.0; // Centers of rings for each meter.
uniform float gloss = 0.15;

varying vec3 spot;

vec3 scatter(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec3 p = spot * eyes;
	p += 0.25 * sin(p.yzx * 2.3) + 0.12 * sin(p.zxy * 5.1);
	vec3 cell = floor(p);
	float near = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 at = floor(cell + vec3(float(x), float(y), float(z)) + 0.5);
				near = min(near, distance(p, at + scatter(at)));
			}
		}
	}
	float ring = near / eyes * bands;
	float fine = 0.5 + 0.5 * sin(ring * 6.283);
	float broad = 0.5 + 0.5 * sin(ring * 1.7 + 1.0);
	ALBEDO = mix(mix(dark, middle, broad), light, fine * fine * (0.3 + 0.5 * broad));
	ROUGHNESS = gloss;
	SPECULAR = 0.6;
}
