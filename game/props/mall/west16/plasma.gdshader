shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
// Threads of light from the middle of a ball to its glass.

uniform float on = 1.0;
uniform float touch = 0.0;
uniform vec3 finger = vec3(0.0, 0.0, 1.0);

varying vec3 place;
varying vec3 eye;

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	vec3 way = normalize(place - eye);
	float light = 0.0;
	for (int i = 0; i < 7; i++) {
		float n = float(i);
		float t = TIME * (0.16 + 0.05 * hash(n)) + n * 11.0;
		vec3 to = normalize(vec3(sin(t * 1.3 + n), sin(t * 0.9 + n * 2.0), cos(t * 1.1 + n * 3.0)));
		to = normalize(mix(to, finger, touch * (i < 5 ? 0.9 : 0.2)));
		vec3 side = normalize(cross(to, vec3(0.31, 0.9, 0.2)));
		vec3 other = cross(to, side);
		for (int k = 1; k <= 9; k++) {
			float along = float(k) / 9.0;
			float bend = 0.022 * sin(along * 3.14159);
			vec3 p = to * along * 0.176 + (side * sin(along * 11.0 + TIME * 7.0 + n) + other * cos(along * 9.0 - TIME * 6.0 + n * 2.0)) * bend;
			vec3 off = cross(p - eye, way);
			light += 0.0000042 / (dot(off, off) + 0.0000045) * (1.15 - along * 0.6);
		}
	}
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	vec3 c = vec3(0.95, 0.42, 1.0) * light * 0.42 + vec3(0.35, 0.2, 0.6) * rim * 0.6;
	ALBEDO = (c * on + vec3(0.12, 0.14, 0.18) * rim * 0.5);
}
