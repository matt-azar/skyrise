shader_type spatial;
// The brightness where the beams meet: rays as fine as an engraver's, and a pale ring or two.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float energy = 1.0;
uniform float size = 13.0;

varying float near;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	near = smoothstep(6.0, 22.0, distance(at, CAMERA_POSITION_WORLD));
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fine = pow(0.5 + 0.5 * cos(a * 48.0 + 0.6 * sin(TIME * 0.2)), 8.0) * (0.55 + 0.45 * cos(a * 12.0));
	float ray = fine * exp(-r * 5.0) * smoothstep(0.03, 0.16, r) * 0.32;
	float hoop = exp(-pow((r - 0.36) * 150.0, 2.0)) * 0.14 + exp(-pow((r - 0.385) * 260.0, 2.0)) * 0.1;
	vec3 color = mix(vec3(1.0, 0.45, 0.38), vec3(1.0, 0.95, 0.9), exp(-r * 6.0));
	ALBEDO = (color * (exp(-r * 8.5) * 0.7 + ray) + vec3(1.0, 0.7, 0.35) * hoop) * smoothstep(1.0, 0.6, r) * energy * near;
	ALPHA = 1.0;
}
