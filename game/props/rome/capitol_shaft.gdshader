shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The light that falls through the oculus, on a cylinder's side.

uniform float strength = 0.06;

void fragment() {
	float up = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	float facing = abs(dot(NORMAL, VIEW));
	ALBEDO = vec3(0.55, 0.68, 1.0) * strength * smoothstep(0.0, 0.55, facing) * mix(0.25, 1.0, up) * smoothstep(0.0, 0.12, 1.0 - up + 0.06);
}
