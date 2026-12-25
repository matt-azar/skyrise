shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A gas flame and the haze of light round it, on one square that always faces the eye.

uniform float level = 1.0; // 1 is full, 0.12 is turned down to a bead.
uniform float phase = 0.0;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, vec4(0.0, size.y, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); // The jet is in the middle.
	float t = TIME * 5.0 + phase;
	float sway = (sin(t * 1.7) + sin(t * 2.9 + 1.0)) * 0.012 * level;
	float tall = 0.34 * (0.25 + 0.75 * level) * (1.0 + 0.05 * sin(t * 3.1) * sin(t * 1.3));
	float up = p.y / tall;
	float wide = 0.13 * (0.35 + 0.65 * level) * sqrt(max(up, 0.0)) * pow(max(1.0 - up, 0.0), 0.6) * 2.1;
	float side = abs(p.x - sway * up * up);
	float body = up > 0.0 && up < 1.0 ? smoothstep(wide, wide * 0.45, side) : 0.0;
	vec3 blue = vec3(0.12, 0.25, 0.9);
	vec3 gold = mix(vec3(1.0, 0.56, 0.16), vec3(1.0, 0.86, 0.52), smoothstep(wide * 0.8, 0.0, side));
	vec3 color = mix(blue, gold * 1.7, smoothstep(0.02, 0.32, up)) * body;
	float haze = max(1.0 - length(p - vec2(0.0, tall * 0.45)), 0.0);
	color += vec3(1.0, 0.62, 0.26) * haze * haze * haze * 0.42 * level;
	ALBEDO = color * smoothstep(0.0, 0.05, level);
}
