shader_type spatial;
// One material draws a whole framed picture, so each costs one draw call.
// Where a vertex's alpha is 1 it shows the picture. Elsewhere it is paint: the
// vertex color, with UV holding roughness and metal.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sheen = 0.55;
instance uniform float glow = 0.06; // Raised while a picture light is on.

void fragment() {
	vec3 print = texture(picture, UV).rgb;
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	bool shows = COLOR.a > 0.5;
	ALBEDO = shows ? print : paint;
	ROUGHNESS = shows ? sheen : UV.x;
	METALLIC = shows ? 0.0 : UV.y;
	SPECULAR = shows ? 0.3 : 0.5;
	EMISSION = (shows ? print : paint * 0.4) * glow;
}
