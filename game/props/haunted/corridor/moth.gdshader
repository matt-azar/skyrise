shader_type spatial;
// A moth on a wall, opening and closing its wings.
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;

void vertex() {
	float own = INSTANCE_CUSTOM.x;
	float beat = max(0.0, sin(TIME * (0.7 + own) + own * 40.0));
	float lift = 0.15 + 1.1 * beat * step(0.55, fract(TIME * 0.05 + own * 7.0));
	float side = abs(VERTEX.x);
	VERTEX.z += side * sin(lift);
	VERTEX.x *= cos(lift);
}

void fragment() {
	vec4 paint = texture(picture, UV);
	ALBEDO = paint.rgb * 0.75;
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.95;
}
