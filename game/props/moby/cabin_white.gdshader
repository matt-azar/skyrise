shader_type spatial;
// Something pale in the dusk, far off among the towers. Never quite an outline.
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix, cull_back;

uniform float amount = 0.0;
uniform vec3 pale : source_color = vec3(0.78, 0.80, 0.80);
uniform vec3 dusk : source_color = vec3(0.36, 0.43, 0.52);

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = mix(dusk, pale, 0.25 + 0.75 * up);
	ALPHA = amount * smoothstep(0.02, 0.6, facing);
}
