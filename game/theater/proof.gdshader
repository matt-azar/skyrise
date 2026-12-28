// A poster as it comes off the press: one ink on cream paper, or all of them.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, hint_default_white;
uniform vec3 ink : source_color;
uniform float printed; // 1 once every color is on.

void fragment() {
	vec3 art = texture(picture, UV).rgb;
	float dark = 1.0 - smoothstep(0.02, 0.7, dot(art, vec3(0.299, 0.587, 0.114)));
	vec3 proof = mix(vec3(0.78, 0.72, 0.58), ink, dark * 0.92);
	ALBEDO = mix(proof, art, printed);
	ROUGHNESS = 0.55;
}
