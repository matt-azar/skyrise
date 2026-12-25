shader_type spatial;
render_mode unshaded;
// The lit fronts of the staircase. Light runs up them.
uniform vec3 color : source_color = vec3(1.0, 0.76, 0.42);
uniform float power = 0.15;
uniform float speed = 0.0;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	float wave = speed == 0.0 ? 1.0 : 0.45 + 0.9 * pow(0.5 + 0.5 * sin(height * 4.5 - TIME * speed), 2.0);
	float tube = 0.6 + 0.4 * abs(sin(UV.x * 3.1416 * 18.0));
	ALBEDO = mix(vec3(0.05, 0.045, 0.04), color * 1.5, power * wave * tube);
}
