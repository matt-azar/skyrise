shader_type spatial;
// Pale light at the edges, thin in the middle, and nothing below the knees.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 color : source_color = vec3(0.55, 0.8, 0.95);
uniform float presence = 1.0;
varying float up;

void vertex() {
	vec3 here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = here.y - NODE_POSITION_WORLD.y;
	float slow = TIME * 0.9;
	VERTEX.x += sin(slow + here.y * 3.1) * 0.012;
	VERTEX.z += sin(slow * 1.3 + here.y * 4.3 + 1.0) * 0.01;
}

void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float wisps = 0.8 + 0.2 * sin(up * 23.0 - TIME * 1.7 + sin(UV.x * 18.0) * 2.0);
	ALBEDO = color;
	ALPHA = clamp((0.16 + 0.95 * edge) * wisps * presence, 0.0, 1.0);
}
