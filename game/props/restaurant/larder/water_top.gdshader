shader_type spatial;
// The top of the lobsters' water, from above: a thin shine that moves.
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz * 14.0;
	vec3 ripple = vec3(cos(at.x + TIME * 1.1) + 0.6 * cos(at.x * 1.7 - at.y + TIME * 1.7), 0.0, sin(at.y * 1.2 - TIME * 0.9) + 0.6 * sin(at.y * 2.1 + at.x + TIME));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.0, 1.0, 0.0) + ripple * 0.05), 0.0)).xyz);
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = vec3(0.3, 0.52, 0.5);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	ALPHA = mix(0.1, 0.55, edge);
}
