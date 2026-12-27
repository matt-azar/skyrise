shader_type spatial;
// Dust that falls from the cliff when the mountain shakes, or where gold turns to dust.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
#include "p84.gdshaderinc"

uniform float thick = 0.4;

void vertex() {
	mat4 turned = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned * mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float soft = p84_clouds(UV * 4.0 + COLOR.r * 30.0) * 1.3;
	ALBEDO = vec3(0.88, 0.82, 0.75) * (finale_sky.rgb * 0.9 + finale_key_a_color.rgb * 0.05 + finale_key_b_color.rgb * 0.36);
	ALPHA = smoothstep(1.0, 0.1, length(p)) * soft * thick * COLOR.a;
}
