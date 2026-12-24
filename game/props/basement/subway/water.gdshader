shader_type spatial;
// Black water that hardly moves.

uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 a = texture(ripples, place.xz * 0.11 + TIME * vec2(0.006, 0.004)).xyz;
	vec3 b = texture(ripples, place.zx * 0.17 - TIME * vec2(0.005, 0.007)).xyz;
	ALBEDO = vec3(0.006, 0.012, 0.011);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	NORMAL_MAP = (a + b) * 0.5;
	NORMAL_MAP_DEPTH = 0.35;
}
