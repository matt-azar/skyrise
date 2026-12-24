shader_type spatial;
render_mode unshaded;
// A small lamp that blinks by itself, so no script has to run.
uniform vec3 color : source_color = vec3(1.0, 0.55, 0.12);
uniform float rate = 0.9;

void fragment() {
	ALBEDO = color * (fract(TIME * rate) < 0.45 ? 2.4 : 0.12);
}
