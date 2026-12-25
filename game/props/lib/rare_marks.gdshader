shader_type spatial;
// A maker's mark, drawn in brown ink on the page of a book.
render_mode shadows_disabled;

uniform sampler2D marks : filter_linear_mipmap, repeat_disable;
instance uniform float which = 0.0;

void fragment() {
	float ink = texture(marks, vec2((UV.x + which) / 7.0, UV.y)).r;
	ALBEDO = mix(vec3(0.78, 0.69, 0.5), vec3(0.09, 0.045, 0.02), ink);
	EMISSION = ALBEDO * 0.08;
	ROUGHNESS = 0.95;
}
