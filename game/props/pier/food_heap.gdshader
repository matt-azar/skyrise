shader_type spatial;
// The body of a heap of popcorn: lobes packed together, with dark gaps. Real pieces lie on top.
varying vec3 spot;
varying vec3 side;

vec3 chance(vec3 p) { return fract(sin(vec3(dot(p, vec3(41.3, 289.1, 117.7)), dot(p, vec3(127.1, 31.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)))) * 43758.5); }

// How far to the nearest lobe's middle, and which way that is.
vec4 lobes(vec3 p) {
	vec3 cell = floor(p), f = fract(p);
	vec4 best = vec4(0.0, 0.0, 0.0, 9.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 step_ = vec3(float(x), float(y), float(z));
		vec3 to = step_ + chance(cell + step_) * 0.8 - f;
		float far = dot(to, to);
		if (far < best.w) best = vec4(to, far);
	}
	return best;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec4 near = lobes(spot * 78.0);
	float far = sqrt(near.w);
	vec3 bump = normalize(side - near.xyz * 1.1);
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	float gold = chance(floor(spot * 40.0)).x;
	ALBEDO = mix(vec3(0.96, 0.88, 0.66), vec3(0.8, 0.58, 0.2), gold * 0.45) * mix(1.0, 0.28, smoothstep(0.35, 0.85, far));
	ROUGHNESS = 0.9;
}
