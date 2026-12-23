shader_type spatial;
// Thin clear glass: nearly invisible face on, bright where it curves away.
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform vec3 tint : source_color = vec3(0.86, 0.95, 0.95);
uniform float body = 0.035;

void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.6);
	ALBEDO = tint * mix(0.12, 0.6, edge) + body * 0.6;
	ALPHA = mix(body, 0.55, edge);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	// A lounge has a lamp somewhere: a soft streak where the glass mirrors upward and to one side.
	vec3 up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float streak = pow(max(dot(up, normalize(vec3(0.55, 0.75, 0.35))), 0.0), 48.0);
	EMISSION = vec3(1.0, 0.8, 0.55) * streak * 0.7 + tint * edge * 0.10;
	ALPHA = clamp(ALPHA + streak * 0.5, 0.0, 1.0);
}
