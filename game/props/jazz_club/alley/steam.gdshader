shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Steam that blows out of a pipe, bends upward and thins, on one upright quad that turns to the eye.
uniform float strength = 0.4;
uniform float rush = 1.0;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float cloud(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0, 1, 0, 0), vec4(cross(side, vec3(0, 1, 0)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float high = 1.0 - UV.y;
	float sway = (cloud(vec2(high * 2.4 - TIME * 0.7 * rush, 3.0)) - 0.5) * high * 0.6;
	float wide = 0.10 + 0.9 * pow(high, 0.75);
	float across = abs(UV.x - 0.5 + sway) * 2.0 / wide;
	vec2 at = vec2((UV.x - 0.5) / wide, high);
	float puff = cloud(at * vec2(2.4, 5.0) - vec2(0.0, TIME * 1.5 * rush)) * 0.65 + cloud(at * vec2(5.0, 11.0) + vec2(7.0, -TIME * 2.4 * rush)) * 0.35;
	ALBEDO = vec3(0.62, 0.60, 0.62);
	ALPHA = strength * smoothstep(1.0, 0.1, across) * smoothstep(0.0, 0.04, high) * smoothstep(1.0, 0.25, high) * smoothstep(0.2, 0.75, puff);
}
