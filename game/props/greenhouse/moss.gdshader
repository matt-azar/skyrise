shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The nap of a moss cushion: tiny stars of green, darker between them.

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Distance to the nearest of a loose grid of points, and which one it is.
vec2 tufts(vec3 p) {
	vec3 cell = floor(p);
	vec3 part = p - cell;
	vec2 best = vec2(1.0, 0.0);
	for (int i = 0; i < 8; i++) {
		vec3 near = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)) + floor(part - 0.5);
		vec3 id = cell + near;
		float number = hash(id);
		vec3 middle = near + 0.5 + 0.95 * (vec3(number, fract(number * 17.3), fract(number * 91.7)) - 0.5);
		float away = distance(part, middle);
		if (away < best.x) {
			best = vec2(away, number);
		}
	}
	return best;
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 star = tufts(spot * 130.0);
	float far = smoothstep(1.5, 4.5, length(VERTEX)); // Too fine to see from there.
	float light = mix(mix(1.9, 0.6, smoothstep(0.05, 0.8, star.x)) * (0.75 + 0.5 * star.y), 1.15, far);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * light;
	ALBEDO.r *= mix(0.85 + 0.4 * star.y, 1.0, far);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	AO = mix(clamp(light, 0.3, 1.0), 0.9, far);
}
