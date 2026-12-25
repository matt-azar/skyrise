shader_type spatial;
// Old glass with foxed edges, and lipstick on it.

uniform sampler2D ink : source_color, filter_linear, repeat_disable;

float speck(vec2 at) {
	return fract(sin(dot(floor(at), vec2(12.99, 78.23))) * 43758.5);
}

void fragment() {
	vec4 mark = texture(ink, UV);
	vec2 in_from = min(UV, 1.0 - UV);
	float edge = smoothstep(0.05, 0.0, min(in_from.x, in_from.y) + speck(UV * 160.0) * 0.025);
	ALBEDO = mix(mix(vec3(0.80, 0.82, 0.80), vec3(0.32, 0.27, 0.2), edge * 0.7), mark.rgb, mark.a);
	METALLIC = 1.0 - max(mark.a, edge * 0.5);
	ROUGHNESS = mix(mix(0.05, 0.5, edge), 0.4, mark.a);
	EMISSION = mark.rgb * 0.08 * mark.a;
}
