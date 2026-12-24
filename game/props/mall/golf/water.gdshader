shader_type spatial;
render_mode unshaded;
uniform float power = 1.0;
varying vec3 here;

void vertex() {
	here = VERTEX;
}

void fragment() {
	vec2 p = here.xz * 9.0;
	float wave = 0.0;
	for (int i = 0; i < 3; i++) {
		p += vec2(sin(p.y * 1.3 + TIME * (0.7 + float(i) * 0.2)), cos(p.x * 1.1 - TIME * 0.6)) * 0.8;
		wave += pow(1.0 - abs(sin(p.x * 0.7 + p.y * 0.5)), 6.0);
	}
	ALBEDO = (vec3(0.0, 0.07, 0.32) + vec3(0.05, 0.5, 0.9) * wave * 0.4) * (0.02 + 0.98 * power);
}
