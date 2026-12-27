shader_type spatial;
// Precious opal: patches that flash a different color from every angle.

uniform vec3 body : source_color = vec3(0.08, 0.1, 0.14);
uniform float patches = 70.0;
uniform float fire = 0.8;

varying vec3 spot;

vec3 scatter(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 p = spot * patches;
	vec3 cell = floor(p);
	float near = 9.0;
	vec3 mine = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 at = floor(cell + vec3(float(x), float(y), float(z)) + 0.5);
				float away = distance(p, at + scatter(at));
				if (away < near) {
					near = away;
					mine = scatter(at + 7.0);
				}
			}
		}
	}
	float turn = dot(eye, normalize(mine - 0.5));
	float bright = pow(abs(sin(turn * 5.0 + mine.x * 6.283)), 4.0) * step(0.25, mine.y);
	vec3 flash = clamp(abs(mod(turn * 1.3 + mine.z * 0.7 + vec3(0.0, 0.667, 0.333), 1.0) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	ALBEDO = body + flash * bright * 0.4;
	EMISSION = flash * bright * fire * 0.5;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
