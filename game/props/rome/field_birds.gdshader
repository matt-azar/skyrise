shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Small dark birds wheeling just under the painted sky, where they look far up.
// Custom data: how wide the circle is, how fast, where it began, and how lazy the wings are.

void vertex() {
	float speed = INSTANCE_CUSTOM.g * (INSTANCE_CUSTOM.a > 0.5 ? 1.0 : -1.0);
	float along = TIME * speed + INSTANCE_CUSTOM.b;
	float beat = sin(TIME * 7.0 + INSTANCE_CUSTOM.b * 5.0) * smoothstep(0.1, 0.6, sin(TIME * 0.4 + INSTANCE_CUSTOM.b * 3.0));
	vec3 v = VERTEX;
	v.y += abs(v.x) * (0.25 + beat * 0.55);
	float heading = -along + (speed > 0.0 ? 0.0 : 3.14159);
	v = vec3(v.x * cos(heading) + v.z * sin(heading), v.y + v.x * 0.0, -v.x * sin(heading) + v.z * cos(heading));
	v.xz += vec2(cos(along), sin(along) * 0.8) * INSTANCE_CUSTOM.r;
	VERTEX = v;
}

void fragment() {
	ALBEDO = vec3(0.012, 0.013, 0.018);
}
