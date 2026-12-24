shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lamps up the high striker. INSTANCE_CUSTOM.x is how high each stands, from 0 to 1, and y is 0 if it is dead.
uniform float level = 0.0;
uniform float idle = 0.0;
varying float lit;

void vertex() {
	float wander = step(0.55, fract(INSTANCE_CUSTOM.x * 4.0 - TIME * 0.4));
	lit = max(step(INSTANCE_CUSTOM.x, level), idle * wander) * INSTANCE_CUSTOM.y;
}

void fragment() {
	float rim = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = mix(vec3(0.12, 0.09, 0.07), vec3(1.0, 0.66, 0.3) * mix(0.8, 2.4, rim), lit);
}
