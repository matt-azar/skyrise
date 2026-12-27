shader_type spatial;
render_mode cull_disabled;
// The painted cloth behind the street: the end of a day, in broad brush strokes,
// with a far skyline and a seam where two widths of canvas meet.

uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.3 + 7.0) * 0.3 + noise(p * 5.1 + 3.0) * 0.15;
}

// A row of far towers: how much of `p` they cover.
float skyline(vec2 p, float across, float low, float high, float seed) {
	float x = p.x * across;
	float column = floor(x);
	float tall = low + (high - low) * pow(hash(vec2(column, seed)), 1.6);
	float middle = abs(fract(x) - 0.5);
	tall += step(middle, 0.28) * 0.02 + step(middle, 0.06) * 0.045 * step(0.6, hash(vec2(column, seed + 3.0)));
	return smoothstep(tall + 0.003, tall - 0.003, p.y);
}

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	// Strokes drag the paint sideways.
	float stroke = noise(vec2(p.x * 9.0, p.y * 120.0)) - 0.5;
	float up = p.y + stroke * 0.035;
	vec3 sky = mix(vec3(0.98, 0.6, 0.3), vec3(0.86, 0.4, 0.34), smoothstep(0.12, 0.34, up));
	sky = mix(sky, vec3(0.42, 0.3, 0.44), smoothstep(0.3, 0.58, up));
	sky = mix(sky, vec3(0.13, 0.2, 0.33), smoothstep(0.52, 0.95, up));
	float glow = exp(-pow(length((p - vec2(0.5, 0.2)) * vec2(2.2, 3.2)), 2.0));
	sky += vec3(0.45, 0.28, 0.1) * glow;
	float puff = cloud(vec2(p.x * 5.0, p.y * 15.0 + 2.0));
	float bank = smoothstep(0.5, 0.72, puff) * smoothstep(0.2, 0.4, p.y) * smoothstep(1.0, 0.6, p.y);
	sky = mix(sky, mix(vec3(0.95, 0.55, 0.42), vec3(0.34, 0.3, 0.42), smoothstep(0.3, 0.62, p.y + puff * 0.1)), bank * 0.75);
	// A thin moon.
	vec2 moon = (p - vec2(0.655, 0.8)) * vec2(1.95, 1.0);
	float disk = smoothstep(0.046, 0.043, length(moon)) * smoothstep(0.036, 0.04, length(moon - vec2(-0.02, 0.012)));
	sky = mix(sky, vec3(0.98, 0.94, 0.8), disk);
	float far = skyline(p, 34.0, 0.16, 0.42, 1.0);
	sky = mix(sky, vec3(0.5, 0.31, 0.36), far * 0.85);
	float near = skyline(p + vec2(0.013, 0.0), 21.0, 0.08, 0.36, 5.0);
	sky = mix(sky, vec3(0.2, 0.17, 0.25), near);
	vec2 cell = floor(p * vec2(190.0, 74.0));
	vec2 dot_at = abs(fract(p * vec2(190.0, 74.0)) - 0.5);
	float window = step(0.8, hash(cell)) * near * smoothstep(0.32, 0.22, max(dot_at.x, dot_at.y));
	vec3 warm = vec3(1.0, 0.72, 0.36);
	sky = mix(sky, warm, window * 0.9);
	// The weave, the seam and bare canvas at the edges.
	sky *= 0.93 + 0.07 * noise(p * vec2(900.0, 520.0)) + stroke * 0.06;
	sky *= 1.0 - 0.18 * smoothstep(0.0022, 0.0, abs(p.x - 0.31));
	float frayed = noise(vec2(p.y * 40.0, 1.0)) * 0.008;
	float bare = max(smoothstep(0.012 + frayed, 0.008 + frayed, min(p.x, 1.0 - p.x)), smoothstep(0.978, 0.985, p.y + frayed * 0.5));
	sky = mix(sky, vec3(0.66, 0.6, 0.48), bare);
	if (!FRONT_FACING) { // The back of it is only canvas, with paint soaked through.
		sky = mix(vec3(0.5, 0.45, 0.36), sky, 0.12) * (0.9 + 0.1 * noise(p * vec2(900.0, 520.0)));
		window = 0.0;
	}
	ALBEDO = sky * 0.82;
	EMISSION = warm * window * 0.35 * power;
	ROUGHNESS = 0.96;
	SPECULAR = 0.1;
}
