shader_type spatial;
// A painted meadow at night, with more fireflies the more singers there are.
render_mode unshaded;

uniform float singers = 0.0;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0, 1.0 - UV.y);
	vec3 c = mix(vec3(0.05, 0.09, 0.13), vec3(0.008, 0.012, 0.035), smoothstep(0.25, 0.95, p.y));
	vec2 star = floor(p * 90.0);
	float s = hash(star.x + star.y * 311.0);
	c += vec3(0.5, 0.55, 0.65) * step(0.992, s) * smoothstep(0.35, 0.8, p.y) * smoothstep(0.5, 0.2, length(fract(p * 90.0) - 0.5));
	c += vec3(0.5, 0.48, 0.4) * smoothstep(0.062, 0.057, distance(p, vec2(1.62, 0.8)));
	float trees = 0.34 + 0.05 * sin(p.x * 5.0) + 0.04 * sin(p.x * 13.0 + 1.0) + 0.02 * sin(p.x * 41.0);
	c = mix(c, vec3(0.012, 0.022, 0.024), smoothstep(0.006, 0.0, p.y - trees));
	for (int layer = 0; layer < 3; layer++) { // Grass.
		float f = 60.0 - float(layer) * 14.0;
		float sway = 0.015 * sin(TIME * 0.7 + p.x * 4.0 + float(layer)) * p.y;
		float x = (p.x + sway) * f + float(layer) * 7.3;
		float blade = hash(floor(x) + float(layer) * 100.0) * 0.2 + 0.12 - float(layer) * 0.025;
		float d = abs(fract(x) - 0.5) * 2.0 - (1.0 - p.y / blade);
		c = mix(c, vec3(0.018, 0.045, 0.03) * (1.0 - 0.28 * float(layer)), smoothstep(0.06, 0.0, d) * step(p.y, blade));
	}
	for (int i = 0; i < 18; i++) {
		float n = float(i);
		if (n >= singers * 3.0) {
			break;
		}
		vec2 at = vec2(hash(n) * 1.9 + 0.05 + 0.05 * sin(TIME * 0.31 + n), 0.12 + 0.3 * hash(n + 9.0) + 0.04 * sin(TIME * 0.43 + n * 2.0));
		float glow = pow(max(0.0, sin(TIME * (0.8 + 0.5 * hash(n + 4.0)) + n * 1.7)), 6.0);
		c += vec3(0.75, 0.95, 0.25) * glow * 0.0011 / (dot(p - at, p - at) + 0.0006);
	}
	ALBEDO = c * 1.3;
}
