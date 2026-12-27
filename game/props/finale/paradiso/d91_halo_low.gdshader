shader_type spatial;
// The brightness where the beams meet: rays as fine as an engraver's, and a pale ring or two.
// This is d91_halo.gdshader for Low: a disc, so that the depth picture need not be made.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float energy = 1.0;
uniform float size = 60.0;

varying float near;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	near = smoothstep(6.0, 22.0, distance(at, CAMERA_POSITION_WORLD));
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	if (near <= 0.0) {
		POSITION = vec4(0.0, 0.0, 0.0, 1.0); // From this near there is nothing of it, so it isn't drawn all over the screen.
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fine = pow(0.5 + 0.5 * cos(a * 48.0 + 0.6 * sin(TIME * 0.2)), 8.0) * (0.55 + 0.45 * cos(a * 12.0));
	float ray = fine * exp(-r * 15.0) * smoothstep(0.006, 0.05, r) * 0.4;
	float hoop = exp(-pow(abs((r - 0.12) * 500.0), 2.0)) * 0.12 + exp(-pow(abs((r - 0.127) * 900.0), 2.0)) * 0.1;
	vec3 color = mix(vec3(1.0, 0.42, 0.34), vec3(1.0, 0.93, 0.87), exp(-r * 9.0));
	float wide = exp(-r * 34.0) * 0.9 + exp(-r * 9.0) * 0.2 + exp(-r * r * 7.0) * 0.1; // Close, and far out over the sky.
	ALBEDO = (color * (wide + ray) + vec3(1.0, 0.7, 0.35) * hoop) * smoothstep(1.0, 0.55, r) * energy * near;
	ALPHA = 1.0;
}
