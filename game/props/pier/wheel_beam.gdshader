shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A lamp's beam. UV.x runs across it and UV.y along it.
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.52);
uniform float strength = 0.075;

void fragment() {
	// The sheet widens, so UV.x bends inside each triangle. A soft edge hides that.
	float across = 1.0 - smoothstep(0.0, 0.5, abs(UV.x - 0.5));
	float face = abs(dot(normalize(NORMAL), VIEW)); // A sheet seen from its edge would show as a line.
	float fade = clamp(1.0 - UV.y, 0.0, 1.0);
	ALBEDO = color * across * across * fade * fade * strength * smoothstep(0.02, 0.4, face);
	ALPHA = 1.0;
}
