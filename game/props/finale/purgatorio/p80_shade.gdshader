shader_type spatial;
// The dark round the foot of a stone that can be moved. The light of the ground is painted, so it has none by itself.
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform float dark = 1.0;

void fragment() {
	float r = distance(UV, vec2(0.5)) * 2.0;
	ALBEDO = vec3(1.0) - vec3(0.62, 0.58, 0.50) * smoothstep(1.0, 0.45, r) * dark;
}
