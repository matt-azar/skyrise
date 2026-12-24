shader_type spatial;
// Deep water behind a small round window: drifting specks.
render_mode unshaded, shadows_disabled, fog_disabled;

varying vec3 view_way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	view_way = VERTEX - eye;
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	if (length(at) > 1.0) {
		discard;
	}
	// Layers farther back slide less, so there is depth behind the glass.
	vec2 way = view_way.xy / max(-view_way.z, 0.05);
	way.y = -way.y;
	vec3 color = mix(vec3(0.004, 0.02, 0.035), vec3(0.012, 0.075, 0.1), clamp(0.6 - at.y * 0.4 - way.y * 0.5, 0.0, 1.0));
	for (int i = 1; i < 4; i++) {
		vec2 p = (at * 0.16 + way * float(i) * 0.5) * (9.0 - float(i)) + vec2(TIME * 0.02 * float(i), TIME * 0.035);
		vec2 cell = floor(p);
		vec2 spot = vec2(hash(cell), hash(cell + 7.0)) * 0.7 + 0.15;
		float speck = smoothstep(0.045, 0.0, length(fract(p) - spot)) * step(0.55, hash(cell + 3.0));
		color += vec3(0.1, 0.22, 0.24) * speck / float(i);
	}
	ALBEDO = color * (1.0 - 0.5 * pow(length(at), 6.0));
}
