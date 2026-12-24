shader_type spatial;
render_mode unshaded, shadows_disabled;
// A row of light bulbs, drawn in one go. Lit ones run along the row if `speed` isn't 0.
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.38);
uniform float glow = 2.2;
uniform float speed = 0.0;
uniform float power = 1.0;
varying float lit;

void vertex() {
	float place = INSTANCE_CUSTOM.x; // Which bulb of each group of three, from 0 to 1.
	float wave = fract(place - TIME * speed);
	lit = speed == 0.0 ? 1.0 : mix(0.25, 1.0, step(wave, 0.5));
	lit *= INSTANCE_CUSTOM.y * power; // Many bulbs are dead, and some have a bad contact.
	float t = TIME * 3.0 + INSTANCE_CUSTOM.w * 900.0;
	lit *= 1.0 - INSTANCE_CUSTOM.z * step(0.35, fract(sin(floor(t * 4.0)) * 43758.5)) * step(0.3, sin(t * 0.37));
}

void fragment() {
	float rim = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = mix(vec3(0.10, 0.085, 0.07), color * mix(0.8, glow, rim), lit);
}
