shader_type spatial;
// Meshes from pool_models.glb that stand in the room, lit like anything else.

uniform vec3 color : source_color = vec3(1.0);
uniform float rough = 0.5;
uniform float metal = 0.0;

void fragment() {
	ALBEDO = color * COLOR.rgb * COLOR.rgb * 2.0;
	ROUGHNESS = rough;
	METALLIC = metal;
}
