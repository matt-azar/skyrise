shader_type spatial;
// The beam of the school lamp: brighter near the lens, soft at its edge, and lost in the water
// a little at a time. UV.y is 0 at the lens and 1 at the far end.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.86, 0.6);

void fragment() {
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float motes = 0.88 + 0.12 * sin(UV.y * 31.0 - TIME * 0.9 + sin(UV.x * 25.0) * 2.0);
	ALBEDO = color * strength * facing * facing * motes * pow(1.0 - UV.y, 1.3) * smoothstep(0.0, 0.03, UV.y) * 0.4;
}
