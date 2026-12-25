shader_type spatial;
// The lapis glass of a reading lamp, white inside. INSTANCE_CUSTOM.x is how brightly it burns.
render_mode cull_disabled, shadows_disabled;

varying flat float lit;

void vertex() {
	lit = INSTANCE_CUSTOM.x;
}

void fragment() {
	float up = UV.y;
	if (FRONT_FACING) {
		ALBEDO = vec3(0.02, 0.05, 0.22);
		ROUGHNESS = 0.12;
		SPECULAR = 0.7;
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		EMISSION = mix(vec3(0.03, 0.1, 0.62), vec3(0.16, 0.3, 0.95), rim) * lit * 0.75;
	} else {
		ALBEDO = vec3(0.75, 0.72, 0.65);
		ROUGHNESS = 0.4;
		EMISSION = vec3(1.0, 0.72, 0.4) * lit * 1.9;
	}
}
