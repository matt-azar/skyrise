shader_type spatial;
// A soft round light that always faces the eye, for a mark that flies away and other small lights.
render_mode unshaded, blend_premul_alpha, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(1.0, 0.86, 0.56);
uniform float strength = 1.0;
uniform float veil = 0.0; // How far it covers what is behind, for a light that is seen before white.
uniform float core = 1.0; // The hard bright point in the middle.

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float halo = pow(max(1.0 - r, 0.0), 2.6);
	float rays = (exp(-abs(q.x) * 26.0) * exp(-abs(q.y) * 4.0) + exp(-abs(q.y) * 26.0) * exp(-abs(q.x) * 4.0)) * max(1.0 - r, 0.0);
	ALBEDO = (color * (halo * 0.8 + rays * 0.5) + vec3(1.0) * exp(-r * r * 420.0) * 3.0 * core) * strength;
	ALPHA = clamp(sqrt(halo) * veil * strength, 0.0, 1.0);
}
