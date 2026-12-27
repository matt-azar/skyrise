shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Wisps that rise and thin out on one upright quad that turns to the eye.
uniform float strength = 0.16;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float cloud(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0, 1, 0, 0), vec4(cross(side, vec3(0, 1, 0)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float high = 1.0 - UV.y;
	float sway = (cloud(vec2(high * 2.0 - TIME * 0.5, 3.0)) - 0.5) * high * 0.5;
	float across = abs(UV.x - 0.5 + sway) * 2.0;
	float puff = cloud(vec2(UV.x * 5.0, high * 5.0 - TIME * 1.1)) * cloud(vec2(UV.x * 9.0 + 7.0, high * 9.0 - TIME * 1.7));
	ALBEDO = vec3(0.85, 0.82, 0.76);
	ALPHA = strength * smoothstep(1.0, 0.2, across) * smoothstep(0.0, 0.12, high) * smoothstep(1.0, 0.35, high) * puff * 3.0;
}
