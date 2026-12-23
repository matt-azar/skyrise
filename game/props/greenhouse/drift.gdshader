shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Petals on the pond. Each swings slowly around the tree and back, by its own
// beat in UV, so it never meets the bridge.

void vertex() {
	float turn = sin(TIME * (0.02 + 0.02 * UV.x) + UV.x * 40.0) * 0.22 * UV.y;
	mat2 around = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xz = around * VERTEX.xz;
	VERTEX.y += sin(TIME * 0.8 + UV.x * 30.0) * 0.0012;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.6;
}
