shader_type spatial;
// Rivers and the park's lake, seen from far above.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz * 0.05;
	float fade = 1.0 - smoothstep(0.2, 2.0, fwidth(p.x) + fwidth(p.y));
	vec2 wave = vec2(sin(p.x * 3.1 + sin(p.y * 2.3)), sin(p.y * 2.7 + sin(p.x * 1.9))) * 0.02 * fade;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(wave.x, 0.0, wave.y, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.02, 0.028);
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
}
