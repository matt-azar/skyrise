shader_type spatial;
// Wings: anything away from the middle line of the body beats up and down.
render_mode cull_disabled, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform bool has_picture = true;
uniform vec4 tint : source_color = vec4(1.0);
uniform float beat = 26.0;
uniform float reach = 1.1;
uniform float glow = 0.12;

void vertex() {
	// INSTANCE_CUSTOM: x is the wings' own time, y is how hard they beat.
	float wing = sin(TIME * beat * (0.85 + 0.3 * INSTANCE_CUSTOM.x) + INSTANCE_CUSTOM.x * 40.0) * INSTANCE_CUSTOM.y;
	VERTEX.y += abs(VERTEX.x) * wing * reach;
	VERTEX.x *= 1.0 - abs(wing) * 0.3;
}

void fragment() {
	vec4 seen = has_picture ? texture(picture, UV) : vec4(1.0);
	ALBEDO = seen.rgb * tint.rgb;
	EMISSION = seen.rgb * tint.rgb * glow;
	ROUGHNESS = 0.95;
	ALPHA = seen.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
