shader_type spatial;
render_mode unshaded, shadows_disabled;
// A sky painted on the ceiling: late afternoon at one end, night at the other.
// `drift` moves the clouds. Nobody should ever see that happen.
uniform float drift = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 3.0) * 0.27 + noise(p * 4.3 + 8.0) * 0.14 + noise(p * 9.0) * 0.09;
}

void fragment() {
	vec2 p = vec2(UV.x * 20.0, UV.y * 7.3);
	float night = smoothstep(0.35, 0.95, UV.x);
	vec3 sky = mix(vec3(0.95, 0.5, 0.36), vec3(0.42, 0.34, 0.62), smoothstep(0.0, 0.45, UV.x));
	sky = mix(sky, vec3(0.045, 0.06, 0.2), night);
	vec2 q = p * vec2(0.42, 0.62) + vec2(drift, 0.0);
	float body = cloud(q);
	float lit = cloud(q + vec2(0.16, 0.05));
	float cover = smoothstep(0.46, 0.66, body);
	vec3 bright = mix(vec3(1.0, 0.85, 0.7), vec3(0.32, 0.33, 0.55), night);
	vec3 shade = mix(vec3(0.78, 0.42, 0.48), vec3(0.09, 0.09, 0.24), night);
	vec3 col = mix(sky, mix(shade, bright, smoothstep(-0.08, 0.1, body - lit + 0.02)), cover);
	vec2 cell = floor(p * 2.6);
	float pick = hash(cell);
	vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.7 + 0.15;
	col += vec3(1.0, 0.95, 0.8) * step(pick, 0.4) * smoothstep(0.075, 0.045, length(fract(p * 2.6) - off)) * night * (1.0 - cover);
	float moon = length(p - vec2(16.6, 2.6));
	col = mix(col, vec3(1.0, 0.95, 0.8) * (0.85 + 0.15 * noise(p * 5.0)), smoothstep(0.52, 0.5, moon) * smoothstep(0.42, 0.44, length(p - vec2(16.85, 2.45))));
	ALBEDO = col * col * 0.75;
}
