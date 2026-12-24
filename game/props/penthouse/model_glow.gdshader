shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A soft halo that always faces the eye.

uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.4);
uniform float strength = 1.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 at = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	at -= normalize(at) * size * 0.6; // Nearer the eye, so it doesn't cut into the wall behind.
	MODELVIEW_MATRIX = mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(at, 1.0));
}

void fragment() {
	float r = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = tint * strength * (r * r * 0.35 + pow(r, 9.0));
}
