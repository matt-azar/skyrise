shader_type spatial;
render_mode cull_disabled;
// A hanging sheet of thin steel. Waves run down it and grow toward the hem.

uniform float amount = 0.0;
uniform float phase = 0.0;
uniform float drop = 1.55;

float bend(vec2 at) {
	float down = clamp(-at.y / drop, 0.0, 1.0);
	float wave = 8.0 * down - phase;
	float shaken = amount * down * (sin(wave) * 0.6 + sin(wave * 1.9 + at.x * 5.0) * 0.28 + at.x * 1.3 * cos(phase * 0.63));
	float dents = 0.005 * sin(at.x * 7.0 + at.y * 3.1) + 0.004 * sin(at.y * 9.0 - at.x * 4.0);
	return shaken + dents;
}

void vertex() {
	vec2 at = VERTEX.xy;
	float here = bend(at);
	float side = bend(at + vec2(0.01, 0.0));
	float up = bend(at + vec2(0.0, 0.01));
	VERTEX.z += here;
	NORMAL = normalize(vec3((here - side) / 0.01, (here - up) / 0.01, 1.0));
}

void fragment() {
	ALBEDO = vec3(0.56, 0.57, 0.57);
	METALLIC = 0.85;
	ROUGHNESS = 0.36;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
