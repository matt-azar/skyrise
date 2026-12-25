shader_type spatial;
// Crumpled gold foil. The sky is black here, so it brings its own glints.

uniform vec3 gold : source_color = vec3(0.86, 0.56, 0.17);

varying vec3 at;
varying vec3 flat_way;

vec3 dice(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

void vertex() {
	at = VERTEX;
	flat_way = NORMAL;
}

void fragment() {
	// The nearest of a few scattered points owns each crease.
	vec3 p = at * 17.0;
	vec3 cell = floor(p);
	float best = 9.0;
	float second = 9.0;
	vec3 owner = vec3(0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 c = cell + vec3(float(x), float(y), float(z));
		vec3 to = c + dice(c + 40.0) - p;
		float far = dot(to, to);
		if (far < best) { second = best; best = far; owner = c; }
		else if (far < second) { second = far; }
	}
	vec3 lean = dice(owner + 91.0) * 2.0 - 1.0;
	float close = 1.0 - smoothstep(5.0, 18.0, length(VERTEX));
	vec3 n = normalize(flat_way + lean * mix(0.25, 0.6, close));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	vec3 back = reflect(-VIEW, NORMAL);
	float glint = smoothstep(0.1, 0.95, back.y * 0.5 + back.x * 0.35 + 0.35);
	float crease = smoothstep(0.0, 0.09, sqrt(second) - sqrt(best));
	ALBEDO = gold * mix(0.75, 1.0, crease);
	METALLIC = 0.3;
	ROUGHNESS = 0.34;
	EMISSION = gold * glint * 0.05;
}
