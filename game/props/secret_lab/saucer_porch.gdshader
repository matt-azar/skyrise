shader_type spatial;
render_mode unshaded, shadows_disabled;
// The hangar from far off: a lit room with nobody in it.

void fragment() {
	vec2 p = UV;
	float ground = smoothstep(0.72, 0.735, p.y);
	vec3 wall = mix(vec3(1.0, 0.86, 0.66), vec3(0.74, 0.62, 0.46), p.y);
	wall *= 0.75 + 0.35 * exp(-pow((p.x - 0.5) * 2.6, 2.0));
	wall *= 1.0 - 0.35 * step(0.985, fract(p.x * 5.0));
	vec3 floor_light = vec3(0.62, 0.55, 0.43) * (0.8 + 0.5 * exp(-pow((p.x - 0.5) * 3.5, 2.0)));
	vec3 color = mix(wall, floor_light, ground);
	color = mix(vec3(0.16, 0.15, 0.14), color, smoothstep(0.0, 0.08, p.y));
	ALBEDO = color * 1.05;
}
