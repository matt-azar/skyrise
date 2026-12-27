shader_type spatial;
render_mode unshaded, shadows_disabled;
// The sea and sky seen out of the port: dusk, a horizon, and snow going down into the water.
varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() { at = VERTEX.xy; }

void fragment() {
	float up = at.y - 0.3; // From the horizon
	vec3 sky = mix(vec3(0.075, 0.105, 0.14), vec3(0.018, 0.028, 0.05), smoothstep(0.0, 0.6, up));
	sky *= 0.8 + 0.4 * noise(at * vec2(2.0, 5.0) + vec2(TIME * 0.01, 0.0));
	float far = 0.03 / max(-up + 0.03, 0.03);
	float swell = noise(vec2(at.x * 9.0 * far + TIME * 0.12, -up * 60.0 * far + TIME * 0.5));
	vec3 sea = mix(vec3(0.005, 0.014, 0.017), vec3(0.03, 0.05, 0.06), smoothstep(0.45, 0.9, swell) * (0.3 + 0.7 * far));
	vec3 color = mix(sea, sky, smoothstep(-0.004, 0.004, up));
	for (int i = 0; i < 2; i++) {
		vec2 cell = at * (16.0 + 9.0 * float(i)) + vec2(TIME * 0.5 + 0.3 * sin(at.y * 5.0), TIME * (1.4 - 0.4 * float(i)));
		vec2 id = floor(cell);
		vec2 spot = vec2(hash(id), hash(id + 7.0)) * 0.6 + 0.2;
		color += vec3(0.16, 0.18, 0.2) * smoothstep(0.1, 0.03, distance(fract(cell), spot)) * step(0.72, hash(id + 3.0));
	}
	ALBEDO = color;
}
