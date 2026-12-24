shader_type spatial;
// A bubble under water, or a drop above it. Solid, so the water in front covers it.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform float top = 10000.0; // Bubbles end at the surface.
uniform bool drop = false;

varying float gone;

void vertex() {
	mat4 turned = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned * mat4(vec4(size, 0, 0, 0), vec4(0, size, 0, 0), vec4(0, 0, size, 0), vec4(0, 0, 0, 1));
	gone = MODEL_MATRIX[3].y - top;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float away = length(at);
	if (gone > -0.02 || away > 1.0) {
		discard;
	}
	float shine = smoothstep(0.45, 0.2, length(at - vec2(-0.35, -0.4)));
	if (!drop && away < 0.72 && shine < 0.3) {
		discard;
	}
	ALBEDO = drop ? vec3(0.45, 0.62, 0.70) + shine * 0.5 : vec3(0.35, 0.72, 0.85) * (0.6 + 0.4 * at.y * -1.0) + shine * 0.8;
}
