shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Water left on a floor, drying from its edges.
varying float wet;
varying vec2 where;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float cloud(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	wet = INSTANCE_CUSTOM.x;
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 off = abs(UV - 0.5) * 2.0;
	float edge = 1.0 - max(off.x, off.y) + (cloud(where * 14.0) - 0.5) * 0.5;
	ALBEDO = vec3(0.16, 0.19, 0.2);
	ROUGHNESS = 0.03;
	SPECULAR = 0.7;
	ALPHA = smoothstep(0.0, 0.2, edge - (1.0 - wet) * 0.8) * 0.32 * min(wet * 3.0, 1.0);
}
