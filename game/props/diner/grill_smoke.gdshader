shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Steam and smoke over whatever cooks. Each copy has its strength in INSTANCE_CUSTOM.x and how dark it is in y.
varying vec3 how;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float cloud(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	how = vec3(INSTANCE_CUSTOM.xy, float(INSTANCE_ID) * 3.7);
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0, 1, 0, 0), vec4(cross(side, vec3(0, 1, 0)), 0.0), MODEL_MATRIX[3]);
	if (how.x <= 0.001) { VERTEX = vec3(0.0); }
}

void fragment() {
	float high = 1.0 - UV.y;
	float sway = (cloud(vec2(high * 2.0 - TIME * 0.5, how.z)) - 0.5) * high * 0.6;
	float across = abs(UV.x - 0.5 + sway) * 2.0 / (0.45 + high * 0.55);
	float puff = cloud(vec2(UV.x * 5.0 + how.z, high * 4.0 - TIME * 1.0)) * cloud(vec2(UV.x * 9.0 + 7.0, high * 8.0 - TIME * 1.6 + how.z));
	ALBEDO = mix(vec3(0.9, 0.88, 0.84), vec3(0.3, 0.29, 0.28), how.y);
	ALPHA = how.x * smoothstep(1.0, 0.1, across) * smoothstep(0.0, 0.1, high) * smoothstep(1.0, 0.3, high) * puff * 2.6;
}
