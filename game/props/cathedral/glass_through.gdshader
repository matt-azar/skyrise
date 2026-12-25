shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Glass held in the hand: whatever is behind it takes its color.

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0);

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	float cut = smoothstep(0.004, 0.012, min(edge.x, edge.y));
	vec3 streak = texture(sheet, UV * 0.7).rgb * 1.3;
	ALBEDO = clamp(pow(color, vec3(0.62)) * streak * 1.35, 0.0, 1.0) * mix(0.45, 1.0, cut);
}
