shader_type spatial;
// Specks that sink in the light, down to the water and a little way into it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.86, 0.55);
uniform float strength = 1.0;
uniform float high = 6.0;

varying float shown;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = fract(own.x - TIME * 0.02 * (0.6 + own.w));
	float r = sqrt(max(own.y, 0.0)) * mix(0.75, 1.5, t);
	float a = own.z * TAU + TIME * 0.1 * (own.w - 0.5);
	vec3 at = MODEL_MATRIX[3].xyz + vec3(cos(a) * r, t * high - 0.9, sin(a) * r);
	float far = distance(at, CAMERA_POSITION_WORLD);
	shown = smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.7, t) * (0.5 + 0.5 * sin(TIME * (0.7 + own.y) + own.z * 50.0)) * smoothstep(0.3, 1.2, far);
	float s = max(0.011, far * 0.0014);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s, 1.0));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = color * exp(-r * r * 5.0) * smoothstep(1.0, 0.8, r) * 1.6;
	ALPHA = clamp(shown * strength, 0.0, 1.0);
}
