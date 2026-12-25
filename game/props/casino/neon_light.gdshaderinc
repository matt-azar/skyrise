uniform float power = 1.0;
uniform int steps = 0; // 0: the script says which groups are lit.
uniform float rate = 0.0; // Steps a second.
uniform int shown = 1048575;

float neon_lit(float marks, float nervous) {
	int now = steps > 0 ? 1 << (int(TIME * rate) % steps) : shown;
	float on = (int(marks + 0.5) & now) != 0 ? 1.0 : 0.0;
	float shake = fract(sin(floor(TIME * 17.0) * 12.9898 + marks) * 43758.5453);
	return on * power * (1.0 - nervous * step(0.72, shake));
}
