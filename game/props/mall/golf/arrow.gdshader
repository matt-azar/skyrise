shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// Which way the ball will go, filling up with how hard.
uniform float power_shown = 0.0;

void fragment() {
	float along = 1.0 - UV.y;
	float side = abs(UV.x - 0.5) * 2.0;
	float chevron = fract(along * 12.0 - side * 0.35 - TIME * 0.7);
	float shape = smoothstep(0.42, 0.5, chevron) * smoothstep(1.0, 0.86, side);
	float full = step(along, power_shown);
	vec3 tint = mix(vec3(0.1, 1.0, 0.5), vec3(1.0, 0.12, 0.1), smoothstep(0.35, 1.0, along));
	vec3 idle = vec3(0.3, 0.65, 0.8) * 0.45 * (1.0 - along);
	ALBEDO = mix(idle, tint * 1.2, full) * shape;
}
