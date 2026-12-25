shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Smoke in the follow spot's beam: brightest near the lens and along the middle.
uniform vec3 tint : source_color = vec3(1.0);
varying float far;

void vertex() {
	far = VERTEX.z;
}

void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint * 0.10 * rim * rim * exp(-far * 0.16);
}
