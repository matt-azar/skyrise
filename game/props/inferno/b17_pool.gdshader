shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// What a desk lamp throws on its desk.

void fragment() {
	vec2 p = (UV - vec2(0.80, 0.36)) * vec2(1.6, 0.8);
	float d = dot(p, p);
	ALBEDO = vec3(1.0, 0.90, 0.66) * (0.055 / (0.05 + d) - 0.05) * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.95, UV.x) * smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.9, UV.y) * 0.22;
}
