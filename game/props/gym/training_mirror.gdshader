shader_type spatial;
render_mode unshaded;
// What the camera behind the glass sees, turned round.

uniform sampler2D view : source_color, filter_linear;

void fragment() {
	vec3 room = texture(view, vec2(1.0 - UV.x, UV.y)).rgb;
	vec2 edge = min(UV, 1.0 - UV) * vec2(4.4, 1.75);
	float seam = smoothstep(0.0, 0.004, abs(fract(UV.x * 4.0 + 0.5) - 0.5) * 1.1);
	ALBEDO = room * vec3(0.90, 0.95, 0.93) * mix(0.45, 1.0, smoothstep(0.0, 0.012, min(edge.x, edge.y))) * mix(0.35, 1.0, seam);
}
