shader_type spatial;
// Specks of light that rise through the chamber.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform float shown = 0.0;
uniform vec3 tone : source_color = vec3(1.0, 0.95, 0.83);
varying float glow;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float seed = fract(at.x * 7.31 + at.z * 3.17);
	float height = mod(at.y - NODE_POSITION_WORLD.y + TIME * (0.06 + seed * 0.09), 4.4);
	at.y = NODE_POSITION_WORLD.y + height;
	at.x += sin(TIME * 0.3 + seed * 20.0) * 0.25;
	glow = smoothstep(0.0, 0.8, height) * smoothstep(4.4, 3.4, height) * (0.4 + 0.6 * sin(TIME * 0.8 + seed * 40.0) * sin(TIME * 0.5 + seed * 9.0));
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(at, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = tone * (1.0 - smoothstep(0.0, 1.0, d)) * max(glow, 0.0) * shown;
}
