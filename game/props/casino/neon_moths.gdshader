shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Moths around a lit sign. INSTANCE_CUSTOM is each one's own luck.

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float t = TIME * (0.7 + luck.x) + luck.y * 40.0;
	float flap = sin(TIME * (22.0 + luck.z * 9.0)) * 0.9;
	vec3 at = VERTEX;
	at.y += abs(VERTEX.x) * flap;
	float turn = t * 2.0 + sin(t * 3.1);
	at.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * at.xz;
	vec3 path = vec3(sin(t * 1.7 + luck.z * 6.0) * 0.5 + sin(t * 4.1) * 0.12, sin(t * 2.3 + luck.w * 6.0) * 0.32 + sin(t * 5.3) * 0.07, cos(t * 1.3 + luck.x * 6.0) * 0.28);
	VERTEX = at + path * (0.5 + luck.w);
}

void fragment() {
	ALBEDO = vec3(0.62, 0.52, 0.38);
	EMISSION = vec3(0.10, 0.075, 0.05);
}
