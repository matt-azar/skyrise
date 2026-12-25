shader_type spatial;
// A paper moon with a lamp inside. Its dark side is only dim, never black.

uniform sampler2D face : source_color, filter_linear_mipmap, repeat_enable;
uniform float age = 0.5; // 0 is new and 0.5 is full.

void fragment() {
	vec3 ground = texture(face, UV).rgb;
	// The same phase from every side, as only a lamp can manage
	float across = NORMAL.x;
	float up = sqrt(max(1.0 - NORMAL.y * NORMAL.y, 0.0001));
	float edge = cos(age * TAU) * up;
	float lit = age < 0.5 ? smoothstep(edge - 0.1, edge + 0.1, across) : smoothstep(edge - 0.1, edge + 0.1, -across);
	vec3 warm = vec3(1.0, 0.83, 0.56) * (0.55 + 0.75 * ground.r);
	ALBEDO = vec3(0.3, 0.28, 0.25) * ground;
	EMISSION = warm * mix(0.09, 1.25, lit);
	ROUGHNESS = 0.9;
}
