shader_type spatial;
// The clear wall of a column: only its edges and its highlights show.
render_mode shadows_disabled, depth_draw_never;

uniform vec3 song_color : source_color = vec3(0.3, 0.6, 0.8);
uniform float sing = 0.0;

void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 5.0);
	ALBEDO = vec3(0.02, 0.05, 0.07);
	EMISSION = mix(vec3(0.12, 0.3, 0.42), song_color, sing * 0.6) * edge * (0.45 + sing * 0.5);
	ROUGHNESS = 0.06;
	SPECULAR = 0.5;
	ALPHA = 0.035 + 0.55 * edge;
}
