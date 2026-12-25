shader_type spatial;
// Those who are in the fire, sunk in its glass: no more than a face, a hand and an outline.
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;

varying float up;
varying vec3 facing;

void vertex() {
	up = VERTEX.y;
	VERTEX += NORMAL * sin(VERTEX.y * 5.0 - TIME * 0.7) * 0.006;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float shade = (1.0 - COLOR.r) * 0.9 + 0.25 * clamp(-facing.y + 0.2, 0.0, 1.0);
	vec3 deep = vec3(0.86, 0.47, 0.14);
	vec3 pale = vec3(1.0, 0.93, 0.78);
	ALBEDO = mix(pale, deep, clamp(shade + 0.15, 0.0, 1.0)) + vec3(0.5, 0.38, 0.2) * pow(abs(edge), 3.0);
	ALPHA = clamp(0.20 + shade * 0.55 + 0.45 * pow(abs(edge), 2.0), 0.0, 0.85) * smoothstep(0.35, 1.15, up) * smoothstep(0.5, 1.6, -VERTEX.z);
}
