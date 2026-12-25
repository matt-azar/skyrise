shader_type spatial;
render_mode unshaded, shadows_disabled;
// A row of light bulbs, drawn in one go. Lit ones run along the row if `speed` isn't 0.
uniform vec3 color : source_color = vec3(1.0, 0.76, 0.42);
uniform float glow = 2.2;
uniform float speed = 0.0;
uniform float power = 1.0;
varying float lit;

void vertex() {
	float wave = fract(INSTANCE_CUSTOM.x - TIME * speed); // x: which bulb of each group of three.
	lit = power * (speed == 0.0 ? 1.0 : mix(0.25, 1.0, step(wave, 0.5)));
}

void fragment() {
	float rim = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = mix(vec3(0.16, 0.13, 0.1), color * mix(0.8, glow, rim), lit);
}
