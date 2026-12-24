shader_type spatial;
// A soft shadow sliding along a wall.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D sheet : filter_linear_mipmap;
uniform float which = 0.0;

void fragment() {
	vec2 at = vec2((clamp(UV.x, 0.01, 0.99) + which) / 7.0, UV.y);
	float dark = texture(sheet, at, 2.0).a;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.06), UV) * smoothstep(vec2(0.0), vec2(0.06), 1.0 - UV);
	ALBEDO = vec3(0.015, 0.01, 0.02);
	ALPHA = dark * 0.62 * edge.x * edge.y;
}
