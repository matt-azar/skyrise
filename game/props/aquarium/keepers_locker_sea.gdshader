shader_type spatial;
// Deep water behind a small round window: drifting specks and, now and then,
// something large and slow going by.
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
	float along = fract(TIME / 46.0) * 14.0 - 4.0;
	vec2 body = at * 0.5 + way * 1.1 - vec2(along, 0.12 * sin(TIME * 0.2));
	float shade = 1.0 - smoothstep(0.75, 1.25, length(body * vec2(0.42, 1.7)));
	color *= 1.0 - 0.75 * shade;
	color += vec3(0.02, 0.12, 0.11) * smoothstep(0.05, 0.0, length(body - vec2(-1.55, 0.05))) * shade * 6.0;
	ALBEDO = color * (1.0 - 0.5 * pow(length(at), 6.0));
}
