shader_type spatial;
render_mode depth_draw_opaque;
// Dust on a table. Red in the picture is how thick it lies.

uniform sampler2D dust : filter_linear, repeat_disable;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float thick = texture(dust, UV).r;
	vec2 grain = floor(UV * vec2(928.0, 464.0));
	vec2 edge = min(UV, 1.0 - UV) * vec2(1.16, 0.58);
	float rim = smoothstep(0.0, 0.02, min(edge.x, edge.y));
	ALBEDO = vec3(0.46, 0.44, 0.4) * (0.82 + 0.3 * dice(grain)) * (0.8 + 0.2 * smoothstep(0.9, 1.0, thick));
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	ALPHA = thick * rim * (0.8 + 0.15 * dice(floor(UV * 9.0)));
}
