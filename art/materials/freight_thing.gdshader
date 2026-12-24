shader_type spatial;
render_mode cull_disabled;
// Things built by FreightMesh: vertex color is paint, UV.x metal, UV.y roughness.

void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = UV.x;
	ROUGHNESS = UV.y;
	SPECULAR = 0.4;
}
