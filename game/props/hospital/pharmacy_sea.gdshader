shader_type spatial;
// A small sea, about the size of a drawer. UV.y runs from the far side to the beach.

varying vec2 shore;

float wave(vec2 p, float t) {
	return sin(p.x * 34.0 + p.y * 61.0 - t * 2.1) * 0.5 + sin(p.x * -21.0 + p.y * 83.0 - t * 2.9) * 0.3 + sin(p.y * 47.0 - t * 1.6) * 0.6;
}

void vertex() {
	shore = UV;
	VERTEX.y += wave(UV * 0.3, TIME) * 0.0016 * (1.0 - UV.y);
}

void fragment() {
	vec2 p = shore * 0.3;
	float reach = 0.80 + 0.055 * sin(TIME * 0.8) + 0.018 * sin(shore.x * 9.0 + TIME * 0.5) + 0.01 * sin(shore.x * 23.0);
	float e = 0.003;
	float h = wave(p, TIME);
	vec3 bump = normalize(vec3(h - wave(p + vec2(e, 0.0), TIME), 6.0, h - wave(p + vec2(0.0, e), TIME)));
	vec3 deep = mix(vec3(0.004, 0.035, 0.075), vec3(0.03, 0.22, 0.27), smoothstep(0.25, 0.85, shore.y));
	float crest = smoothstep(1.0, 1.35, h) * 0.35;
	float foam = smoothstep(0.045, 0.0, abs(shore.y - reach + 0.02)) * (0.6 + 0.4 * sin(shore.x * 70.0 + sin(shore.y * 90.0) * 2.0));
	float wet = smoothstep(0.94, 0.86, shore.y);
	vec3 sand = mix(vec3(0.60, 0.47, 0.29), vec3(0.32, 0.23, 0.13), wet);
	float land = smoothstep(-0.006, 0.006, shore.y - reach);
	ALBEDO = mix(deep + vec3(crest), sand, land) + vec3(foam) * (1.0 - land * 0.6);
	EMISSION = (1.0 - land) * (deep * 0.35 + vec3(crest) * 0.12);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(mix(bump, vec3(0.0, 1.0, 0.0), land), 0.0)).xyz);
	ROUGHNESS = mix(0.12, 0.9, land);
}
