shader_type spatial;
render_mode cull_disabled;
// A sheet with somebody's idea of a ghost under it: folds that drift at the hem.
uniform vec3 linen : source_color = vec3(0.8, 0.77, 0.7);

void vertex() {
	float hem = clamp(1.0 - VERTEX.y / 1.4, 0.0, 1.0);
	float angle = atan(VERTEX.x, VERTEX.z);
	vec3 out_way = vec3(sin(angle), 0.0, cos(angle));
	VERTEX += out_way * hem * 0.035 * sin(angle * 5.0 + TIME * 1.6);
	VERTEX.y += hem * 0.03 * sin(angle * 3.0 - TIME * 2.1);
}

void fragment() {
	ALBEDO = linen;
	ROUGHNESS = 0.95;
	EMISSION = linen * 0.05;
}
