shader_type spatial;
// Light hanging in damp air: a soft disc that always faces the eye, or with
// `beam` the sides of a cone that fade downward and at the edges.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength = 1.0; // For all of them at once: none out on the road.
uniform bool beam = false;
instance uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	if (!beam) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
				INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	float far = length(VERTEX);
	float amount;
	if (beam) {
		amount = pow(abs(dot(NORMAL, VIEW)), 2.5) * pow(1.0 - UV.y, 1.6);
	} else {
		float out_ = length(UV - 0.5) * 2.0;
		amount = pow(max(1.0 - out_, 0.0), 2.6);
	}
	ALBEDO = tint.rgb * tint.a * amount * strength * exp(-far * 0.025);
	ALPHA = 1.0;
}
