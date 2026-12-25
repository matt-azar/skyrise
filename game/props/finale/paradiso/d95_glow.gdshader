shader_type spatial;
// The glow round a lit window: small and strong, with a wide soft foot. It faces the eye.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;

uniform float power = 0.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0) + vec4(VERTEX.xy * size, 0.0, 0.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(0.8, 1.0));
	float light = 0.006 / (r * r + 0.006) + 0.05 * exp(-r * 4.0);
	ALBEDO = vec3(1.0, 0.62, 0.26) * light * smoothstep(1.0, 0.3, r) * power;
}
