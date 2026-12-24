shader_type spatial;
// Thick clear acrylic: nearly invisible straight on, a mirror at the edge.
render_mode cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.35, 0.6, 0.62);
uniform float mirror = 0.5;

void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0);
	ALBEDO = tint * 0.15;
	ROUGHNESS = 0.04;
	SPECULAR = mirror;
	ALPHA = mix(0.04, 0.4, edge);
}
