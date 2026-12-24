shader_type spatial;
render_mode cull_disabled;
// Tufts of withered grass, leaning with the wind.

varying vec3 tint;

void vertex() {
	float up = UV.y / 0.24;
	vec3 at = MODEL_MATRIX[3].xyz;
	float gust = sin(TIME * 1.3 + at.x * 0.5 + at.z * 0.35) * 0.6 + sin(TIME * 3.1 + at.x * 1.7 + INSTANCE_CUSTOM.r * 6.0) * 0.25;
	VERTEX.xz += (inverse(mat3(MODEL_MATRIX)) * vec3(0.05, 0.0, 0.025)).xz * (gust + 0.6) * up * up;
	tint = mix(vec3(0.19, 0.17, 0.08), vec3(0.42, 0.33, 0.16), INSTANCE_CUSTOM.r) * mix(0.8, 1.5, up);
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
